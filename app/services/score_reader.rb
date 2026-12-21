require "base64"

# Reads a screenshot or photo of a scorecard and returns the line scores
# (Tara, Dec 8 2026: "players aren't going to use this if it's not easy").
# Uses the Claude API, which costs money per read, so every read is gated:
#   - sign-in + team member (the controller),
#   - no key on the server → off (people type their score instead),
#   - one paid read per match: the next teammate reuses the first read free,
#     and none once the team result and line scores are in,
#   - ScoreRead::PER_USER_PER_DAY reads per player a day,
#   - ScoreRead.monthly_limit reads a month for the whole site.
# The API key lives only on the server (/root/secrets/anthropic_api_key).
class ScoreReader
  MAX_BYTES = 5 * 1024 * 1024
  PER_MATCH = 3 # paid tries per match (a blurry photo, then a better one)
  IMAGE_TYPES = %w[image/jpeg image/png image/webp image/gif].freeze

  Result = Data.define(:ok, :read, :message)

  # Tests put a fake Claude client here.
  class_attribute :client_override, default: nil

  def self.model
    ENV["SCORE_READER_MODEL"].presence || "claude-opus-5-5"
  end

  def self.configured?
    ENV["ANTHROPIC_API_KEY"].present?
  end

  # Why this player can't read a screenshot for this match now, or nil.
  def self.blocked_reason(user, match)
    return "Reading screenshots isn't switched on yet. Please type your score." unless configured?
    return "This match already has its scores." if match.line_scores_in?
    return nil if cached_read(match)
    return "Screenshot reading is paused for this month. Please type your score." if ScoreRead.month_full?
    return "This match's pictures couldn't be read. Please type your score." if ScoreRead.where(match: match).count >= PER_MATCH
    if ScoreRead.reads_today(user) >= ScoreRead::PER_USER_PER_DAY
      return "You've read #{ScoreRead::PER_USER_PER_DAY} screenshots today. Please type your score, or try again tomorrow."
    end
    nil
  end

  def self.available?(user, match)
    blocked_reason(user, match).nil?
  end

  def self.cached_read(match)
    ScoreRead.succeeded.where(match: match).order(created_at: :desc).first
  end

  def initialize(user:, match:, file:, client: nil)
    @user = user
    @match = match
    @file = file
    @client = client
  end

  def call
    if (why = self.class.blocked_reason(@user, @match))
      return Result.new(ok: false, read: nil, message: why)
    end
    if (cached = self.class.cached_read(@match))
      return Result.new(ok: true, read: cached, message: nil)
    end
    return Result.new(ok: false, read: nil, message: "Please pick a screenshot or photo.") if @file.blank?

    type = @file.content_type.to_s
    unless IMAGE_TYPES.include?(type)
      return Result.new(ok: false, read: nil, message: "That file isn't a picture Court Report can read (use a screenshot or JPG/PNG photo).")
    end
    bytes = @file.read
    if bytes.bytesize > MAX_BYTES
      return Result.new(ok: false, read: nil, message: "That picture is too big (over 5 MB). Try a screenshot instead of a photo.")
    end

    ask_claude(bytes, type)
  end

  private

  def ask_claude(bytes, type)
    read = ScoreRead.new(user: @user, match: @match, model: self.class.model)
    response = client.messages.create(
      model: self.class.model.to_sym,
      max_tokens: 4000,
      output_config: { effort: :low, format: { type: :json_schema, schema: SCHEMA } },
      messages: [ {
        role: "user",
        content: [
          { type: "image", source: { type: "base64", media_type: type, data: Base64.strict_encode64(bytes) } },
          { type: "text", text: prompt }
        ]
      } ]
    )
    read.input_tokens = response.usage.input_tokens.to_i
    read.output_tokens = response.usage.output_tokens.to_i
    text = response.content.select { |b| b.type == :text }.map(&:text).join
    data = JSON.parse(text)
    if Array(data["lines"]).empty?
      read.status = "empty"
      read.result_json = text
      read.save!
      return Result.new(ok: false, read: read, message: data["note"].presence || "I couldn't find any scores in that picture. Please type your score.")
    end
    read.status = "ok"
    read.result_json = text
    read.save!
    Result.new(ok: true, read: read, message: nil)
  rescue JSON::ParserError, Anthropic::Errors::Error => e
    read.status = "failed"
    read.error = e.class.name.demodulize
    read.save!
    Rails.logger.warn("[ScoreReader] #{e.class}: #{e.message}")
    Result.new(ok: false, read: read, message: "Sorry, that picture couldn't be read just now. Please type your score.")
  end

  def client
    @client ||= self.class.client_override || Anthropic::Client.new(api_key: ENV.fetch("ANTHROPIC_API_KEY"), timeout: 60, max_retries: 1)
  end

  def prompt
    team = @match.tennis_team
    lines = team.lineup_slot_plan.keys.map { |(t, p)| t == "singles" ? "Singles #{p}" : (team.doubles_line_level(p) ? "#{team.doubles_line_level(p)} Doubles" : "Doubles #{p}") }
    <<~TEXT
      This picture should show the results of one tennis team match (a scorecard, a league web page, or a text message).
      Our team: #{team.name}. Opponent: #{@match.opponent}. Date: #{@match.match_date.to_date.iso8601}.
      The match has these lines: #{lines.join(", ")}.
      For every line you can read, give: line_type (singles or doubles), line_number (1 = first singles or first doubles line
      of that type; for a level like "4.0 Doubles" give the level as line_label), our_players and their_players as written,
      each set as games for OUR team and for THEIRS (a 10-point match tiebreak counts as a set: e.g. 10-7), and our_result.
      Our players (#{team.name} roster): #{roster_names(team).join(", ")}.
      Work out which side is ours by these PLAYER NAMES first: scorecards often list only the players, not the team
      names. Names may be written as first names, last names, nicknames or initials; a pair with any of our players is our
      side, and its scores are OUR games. Use the team names only when no player name matches.
      If the lines aren't numbered, number them in the order they appear on the picture.
      Only if neither the player names nor the team names tell you which side is ours, say so in note and leave lines empty.
      Only report what is in the picture. Never guess a score you can't read.
    TEXT
  end

  # Everyone on the team, subs and past players too: a handwritten card names
  # whoever played (Tara, Dec 11 2026: "read the players on the team").
  def roster_names(team)
    names = team.team_memberships.includes(:user).filter_map { |m| m.user&.name.presence }
    names += team.team_subs.includes(:user).filter_map { |s| s.user&.name.presence }
    names.uniq.first(80)
  end

  SCHEMA = {
    type: "object",
    additionalProperties: false,
    required: %w[lines note],
    properties: {
      note: { type: "string" },
      lines: {
        type: "array",
        items: {
          type: "object",
          additionalProperties: false,
          required: %w[line_type line_number line_label our_players their_players sets our_result],
          properties: {
            line_type: { type: "string", enum: %w[singles doubles] },
            line_number: { type: "integer" },
            line_label: { type: "string" },
            our_players: { type: "array", items: { type: "string" } },
            their_players: { type: "array", items: { type: "string" } },
            sets: {
              type: "array",
              items: {
                type: "object", additionalProperties: false, required: %w[ours theirs],
                properties: { ours: { type: "integer" }, theirs: { type: "integer" } }
              }
            },
            our_result: { type: "string", enum: %w[win loss unknown] }
          }
        }
      }
    }
  }.freeze
end
