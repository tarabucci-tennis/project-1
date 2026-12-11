#!/bin/bash
# Shared by bin/force-deploy.sh and bin/auto-deploy.sh (Tara, Nov 29 2026).
#
# 1. The app's secret (SECRET_KEY_BASE) lives ONLY on the server, in
#    /root/secrets/secret_key_base, never in GitHub. The first deploy after
#    this change creates it with a new random value. That signs everyone out
#    once (they just sign in again). config/master.key and
#    config/credentials.yml.enc were removed from the repo because the key
#    had been public.
#
# 2. cr_git_fetch downloads the latest main from GitHub. When the deploy
#    workflow passes GH_TOKEN (a short-lived read-only token GitHub creates
#    for each run), it signs in with it, so deploys keep working when the
#    repository is private. Without GH_TOKEN it fetches anonymously, which
#    only works while the repository is public.

SECRETS_DIR="/root/secrets"
SECRET_FILE="$SECRETS_DIR/secret_key_base"

mkdir -p "$SECRETS_DIR"
chmod 700 "$SECRETS_DIR"

if [ ! -s "$SECRET_FILE" ]; then
  echo "[secrets] Creating a new app secret in $SECRET_FILE (everyone will be signed out once)."
  ( umask 077
    if command -v openssl >/dev/null 2>&1; then
      openssl rand -hex 64 > "$SECRET_FILE"
    else
      head -c 64 /dev/urandom | od -An -tx1 -v | tr -d ' \n' > "$SECRET_FILE"
    fi )
fi
chmod 600 "$SECRET_FILE"

SECRET_KEY_BASE=$(tr -d '[:space:]' < "$SECRET_FILE")
if [ ${#SECRET_KEY_BASE} -lt 64 ]; then
  echo "[secrets] ERROR: $SECRET_FILE looks wrong (too short). Aborting."
  exit 1
fi
export SECRET_KEY_BASE

# 3. Cloudflare Turnstile (the sign-up "are you human?" check, Nov 30 2026). Optional:
#    put the keys in these two files (never in GitHub). No files = the check is off.
TURNSTILE_SITE_KEY=""
TURNSTILE_SECRET_KEY=""
[ -s "$SECRETS_DIR/turnstile_site_key" ] && TURNSTILE_SITE_KEY=$(tr -d '[:space:]' < "$SECRETS_DIR/turnstile_site_key")
[ -s "$SECRETS_DIR/turnstile_secret_key" ] && TURNSTILE_SECRET_KEY=$(tr -d '[:space:]' < "$SECRETS_DIR/turnstile_secret_key")
export TURNSTILE_SITE_KEY TURNSTILE_SECRET_KEY
if [ -n "$TURNSTILE_SITE_KEY" ] && [ -n "$TURNSTILE_SECRET_KEY" ]; then
  echo "[secrets] Turnstile check: ON"
else
  echo "[secrets] Turnstile check: off (no keys in $SECRETS_DIR)"
fi

# 4. Screenshot reader (Claude API, Dec 8 2026). Optional: the Anthropic API key in
#    $SECRETS_DIR/anthropic_api_key (never in GitHub). No file = the reader is off
#    and players type their scores. A number in score_reader_monthly_limit
#    changes the site's monthly read cap (default 300).
ANTHROPIC_API_KEY=""
SCORE_READER_MONTHLY_LIMIT=""
[ -s "$SECRETS_DIR/anthropic_api_key" ] && ANTHROPIC_API_KEY=$(tr -d '[:space:]' < "$SECRETS_DIR/anthropic_api_key")
[ -s "$SECRETS_DIR/score_reader_monthly_limit" ] && SCORE_READER_MONTHLY_LIMIT=$(tr -dc '0-9' < "$SECRETS_DIR/score_reader_monthly_limit")
export ANTHROPIC_API_KEY SCORE_READER_MONTHLY_LIMIT
if [ -n "$ANTHROPIC_API_KEY" ]; then
  echo "[secrets] Screenshot reader: ON"
else
  echo "[secrets] Screenshot reader: off (no key in $SECRETS_DIR)"
fi

# 5. Email sending (Gmail, Dec 11 2026). Reset and lineup emails need the Gmail address and its
#    16-letter app password. Put them in $SECRETS_DIR/smtp_username and $SECRETS_DIR/smtp_password
#    (never in GitHub). Older droplets kept them in /root/.smtp_credentials (SMTP_USERNAME=... and
#    SMTP_PASSWORD=... lines); that file is still read if the two new files are missing.
#    Before this, force-/auto-deploy never passed them to the site, so no email ever sent.
SMTP_USERNAME=""
SMTP_PASSWORD=""
[ -s "$SECRETS_DIR/smtp_username" ] && SMTP_USERNAME=$(tr -d '[:space:]' < "$SECRETS_DIR/smtp_username")
[ -s "$SECRETS_DIR/smtp_password" ] && SMTP_PASSWORD=$(tr -d '[:space:]' < "$SECRETS_DIR/smtp_password")
if { [ -z "$SMTP_USERNAME" ] || [ -z "$SMTP_PASSWORD" ]; } && [ -s /root/.smtp_credentials ]; then
  # Read the old file line by line instead of running it as a script.
  _cr_smtp_val() { grep -E "^[[:space:]]*(export[[:space:]]+)?$1=" /root/.smtp_credentials | tail -1 | cut -d= -f2- | tr -d "\"' [:space:]"; }
  [ -z "$SMTP_USERNAME" ] && SMTP_USERNAME=$(_cr_smtp_val SMTP_USERNAME)
  [ -z "$SMTP_PASSWORD" ] && SMTP_PASSWORD=$(_cr_smtp_val SMTP_PASSWORD)
  unset -f _cr_smtp_val
fi
# Which email service to use (Dec 11 2026). DigitalOcean blocks Gmail's ports, so these point
# at a service on port 2525. Optional; blank = the Gmail defaults in production.rb.
SMTP_ADDRESS=""; SMTP_PORT=""; SMTP_FROM=""
[ -s "$SECRETS_DIR/smtp_address" ] && SMTP_ADDRESS=$(tr -d '[:space:]' < "$SECRETS_DIR/smtp_address")
[ -s "$SECRETS_DIR/smtp_port" ] && SMTP_PORT=$(tr -dc '0-9' < "$SECRETS_DIR/smtp_port")
[ -s "$SECRETS_DIR/smtp_from" ] && SMTP_FROM=$(head -1 "$SECRETS_DIR/smtp_from" | tr -d '\r')
export SMTP_USERNAME SMTP_PASSWORD SMTP_ADDRESS SMTP_PORT SMTP_FROM
if [ -n "$SMTP_USERNAME" ] && [ -n "$SMTP_PASSWORD" ]; then
  echo "[secrets] Email sending: ON"
else
  echo "[secrets] Email sending: off (no smtp_username/smtp_password in $SECRETS_DIR)"
fi

cr_git_fetch() {
  if [ -n "$GH_TOKEN" ]; then
    local auth
    auth=$(printf 'x-access-token:%s' "$GH_TOKEN" | base64 | tr -d '\n')
    git -c http.extraheader="AUTHORIZATION: basic $auth" fetch origin main --quiet
  else
    git fetch origin main --quiet
  fi
}
