# One paid screenshot read (Tara, Dec 8 2026). Rows are the spending record:
# the caps below count them, and /admin/score-reads shows them.
class ScoreRead < ApplicationRecord
  belongs_to :user
  belongs_to :match

  PER_USER_PER_DAY = 5

  # Dollars per million tokens (input, output), Dec 2026 list prices.
  PRICES = {
    "claude-opus-5-5" => [ 4.0, 20.0 ],
    "claude-sonnet-5-5" => [ 2.0, 10.0 ],
    "claude-haiku-5-5" => [ 0.10, 0.50 ]
  }.freeze

  scope :this_month, -> { where(created_at: Time.current.beginning_of_month..) }
  scope :succeeded, -> { where(status: "ok") }

  # The most reads a month before the reader switches off (falls back to
  # typing). Change it without code: put a number in
  # /root/secrets/score_reader_monthly_limit on the server.
  def self.monthly_limit
    (ENV["SCORE_READER_MONTHLY_LIMIT"].presence || 300).to_i
  end

  def self.month_full?
    this_month.count >= monthly_limit
  end

  def self.reads_today(user)
    where(user: user, created_at: Time.current.beginning_of_day..).count
  end

  def cost_dollars
    price_in, price_out = PRICES.fetch(model.to_s, PRICES["claude-opus-5-5"])
    (input_tokens.to_i * price_in + output_tokens.to_i * price_out) / 1_000_000.0
  end

  def self.cost_dollars(scope = all)
    scope.to_a.sum(&:cost_dollars)
  end

  def lines
    JSON.parse(result_json.presence || "{}").fetch("lines", [])
  rescue JSON::ParserError
    []
  end
end
