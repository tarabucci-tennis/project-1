#!/bin/bash
# Force deploy — pull latest main, rebuild image, restart container,
# run db:migrate. Unlike bin/auto-deploy.sh this has no "no new
# commits" short-circuit so it ALWAYS does a full rebuild.
#
# IMPORTANT: This script does NOT run db:seed. The seed file is
# destructive — it wipes every team_membership for your four teams
# and recreates them from scratch, which would blow away every real
# teammate's join. If you need to reset the seeded data, run
# `bash /root/app/bin/seed.sh` manually.
#
# Usage on the droplet:
#   bash /root/app/bin/force-deploy.sh

set -e

APP_DIR="/root/app"
LOG_PREFIX="[$(date '+%H:%M:%S')]"

cd "$APP_DIR"

# App secret + GitHub sign-in for private repos (see bin/server-secrets.sh).
source "$APP_DIR/bin/server-secrets.sh"

# SKIP_FETCH=1 rebuilds the code already on the droplet without contacting
# GitHub. Use it for a manual recovery when the repository is private:
#   SKIP_FETCH=1 bash /root/app/bin/force-deploy.sh
if [ "$SKIP_FETCH" = "1" ]; then
  echo "$LOG_PREFIX SKIP_FETCH=1: rebuilding the code already here (no GitHub download)."
else
  echo "$LOG_PREFIX Pulling latest main from GitHub..."
  cr_git_fetch
  git checkout main 2>&1 || true
  git reset --hard origin/main
fi
echo "$LOG_PREFIX Now at: $(git rev-parse --short HEAD) $(git log -1 --pretty=%s)"

echo "$LOG_PREFIX Building Docker image..."
docker build -t project-1 .

echo "$LOG_PREFIX Stopping old container..."
docker stop project-1 >/dev/null 2>&1 || true
docker rm   project-1 >/dev/null 2>&1 || true

echo "$LOG_PREFIX Starting new container..."
docker run -d \
  -p 80:80 \
  -p 443:443 \
  -e "SECRET_KEY_BASE=$SECRET_KEY_BASE" \
  -e "TURNSTILE_SITE_KEY=$TURNSTILE_SITE_KEY" \
  -e "TURNSTILE_SECRET_KEY=$TURNSTILE_SECRET_KEY" \
  -e "ANTHROPIC_API_KEY=$ANTHROPIC_API_KEY" \
  -e "SCORE_READER_MONTHLY_LIMIT=$SCORE_READER_MONTHLY_LIMIT" \
  -e "SMTP_USERNAME=$SMTP_USERNAME" \
  -e "SMTP_PASSWORD=$SMTP_PASSWORD" \
  -e "SMTP_ADDRESS=$SMTP_ADDRESS" \
  -e "SMTP_PORT=$SMTP_PORT" \
  -e "SMTP_FROM=$SMTP_FROM" \
  -e "TLS_DOMAIN=yourcourtreport.com,www.yourcourtreport.com" \
  -v /root/storage:/rails/storage \
  -v /root/thruster-storage:/rails/.thruster \
  --name project-1 \
  --restart unless-stopped \
  project-1

sleep 5

if ! docker ps --filter "name=project-1" --filter "status=running" --format '{{.Names}}' | grep -q "project-1"; then
  echo "$LOG_PREFIX ERROR: Container failed to start. Check: docker logs project-1"
  exit 1
fi

echo "$LOG_PREFIX Running migrations (seeds intentionally skipped)..."
docker exec project-1 bin/rails db:migrate

echo "$LOG_PREFIX =============================="
echo "$LOG_PREFIX DEPLOY COMPLETE"
echo "$LOG_PREFIX (To reseed sample data, run: bash /root/app/bin/seed.sh)"
echo "$LOG_PREFIX =============================="
