require "net/http"

# Cloudflare Turnstile, the "are you human?" check on sign-up and forgot-password
# (Tara, Nov 30 2026, after spam accounts). Most people see nothing; sometimes a
# single checkbox. Keys live ONLY on the server (/root/secrets/turnstile_site_key and
# /root/secrets/turnstile_secret_key, read by bin/server-secrets.sh). With no keys the
# check is simply off and the forms work as before.
module Turnstile
  VERIFY_URL = URI("https://challenges.cloudflare.com/turnstile/v0/siteverify")
  SCRIPT_URL = "https://challenges.cloudflare.com/turnstile/v0/api.js".freeze

  module_function

  def site_key = ENV["TURNSTILE_SITE_KEY"].to_s.strip
  def secret_key = ENV["TURNSTILE_SECRET_KEY"].to_s.strip
  def enabled? = site_key.present? && secret_key.present?

  # True when the visitor passed, or when the check is off. If Cloudflare can't be
  # reached at all, we let the person through (the hidden spam box, the timing check
  # and the hourly limit still apply) rather than lock real players out.
  def passed?(token, remote_ip)
    return true unless enabled?
    return false if token.blank?

    res = Net::HTTP.start(VERIFY_URL.host, VERIFY_URL.port, use_ssl: true, open_timeout: 5, read_timeout: 5) do |http|
      http.post(VERIFY_URL.path, URI.encode_www_form(secret: secret_key, response: token, remoteip: remote_ip))
    end
    JSON.parse(res.body)["success"] == true
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
    Rails.logger.warn "[turnstile] couldn't reach Cloudflare (#{e.class}); letting the request through"
    true
  rescue JSON::ParserError
    false
  end
end
