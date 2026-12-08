# Any player uploads her own TennisLink "Individual Player Record" file
# (Send To Excel) and her USTA matches land on HER profile's Match History.
#
# - Rows are saved as PlayerMatch (source "usta", keyed by USTA match id +
#   line), so re-uploading the newest file adds new matches and never
#   duplicates old ones. Nothing is ever deleted.
# - The same lines also go into UstaLine (the Ratings history), as the
#   captain-only upload already did.
# - A USTA row on the same day as a Court Report USTA line she played is
#   counted once (PlayerRecord), from the Court Report line.
# - The file must be hers: TennisLink prints the player's name at the top, and
#   it has to match her Court Report name (same last name and first initial,
#   so "Jaci" / "Jaclyn" still pass). Admins may upload anyone's.
class UstaPlayerResultsImport
  SOURCE = "usta".freeze
  LEAGUE = "USTA".freeze

  Outcome = Struct.new(:status, :added, :updated, :total, :file_name, :lines_filled, keyword_init: true) do
    def ok? = status == :ok
  end

  def initialize(user, result, by: user)
    @user = user
    @result = result
    @by = by
  end

  def self.call(user, html, by: user)
    new(user, UstaResultsParser.parse(html), by: by).call
  end

  def call
    return Outcome.new(status: :empty) if @result.leagues.empty?
    unless @by&.admin? || self.class.same_person?(@result.player_name, @user.name)
      return Outcome.new(status: :wrong_player, file_name: @result.player_name)
    end

    added = updated = 0
    PlayerMatch.transaction do
      @result.leagues.each do |league|
        league.matches.each do |m|
          next if m.match_id.blank? || m.match_type.blank? || m.date.nil?

          pm = @user.player_matches.find_or_initialize_by(source: SOURCE, source_key: "#{m.match_id}-#{m.match_type}")
          was_new = pm.new_record?
          pm.assign_attributes(
            league: LEAGUE, division: league.name,
            played_on: m.date, date_label: m.date.strftime("%-m/%-d/%Y"),
            match_label: "USTA League", line_label: line_label(m),
            partner: m.our_players.reject { |n| self.class.same_person?(n, @result.player_name) }.first,
            opponents: m.opponents.join(" / "),
            score: m.score, result: m.won ? "win" : "loss"
          )
          next unless pm.changed?

          pm.save!
          was_new ? added += 1 : updated += 1
        end
      end
      UstaLine.import(@result, uploaded_by: @by)
    end
    # Her line on her Court Report team's match, so team stats count it too.
    filled = UstaPlayerLineFill.call(@user, @result)

    Outcome.new(status: :ok, added: added, updated: updated, total: @result.match_count,
                file_name: @result.player_name, lines_filled: filled)
  end

  # "Jaclyn Groenen" ~ "Jaci Groenen": same last name and first initial.
  def self.same_person?(a, b)
    x = parts(a)
    y = parts(b)
    return false if x.empty? || y.empty?
    return true if x == y

    x.last == y.last && x.first[0] == y.first[0]
  end

  def self.parts(name)
    I18n.transliterate(name.to_s).downcase.gsub(/[^a-z\s'-]/, " ").split
  end

  private

  # "#1 Doubles" → "1D", like the other league rows.
  def line_label(m)
    return m.match_type if m.position.to_i.zero?
    "#{m.position}#{m.line_type == 'singles' ? 'S' : 'D'}"
  end
end
