# A player's record with each doubles partner (Tara, Dec 13 2026: "your
# record with each partner"). Plain facts only: wins, losses, games won and
# lost, and the last day they played together. Never a "best partner" or a
# win % ranking.
#
# Split by league, never blended (Tara, Dec 8 2026): one list for USTA, one
# for Del-Tri, one for Bux-Mont, one for Inter-Club. Built from the same
# PlayerRecord lines as the rest of the profile, so the numbers agree.
#
#   PartnerRecords.new(record).leagues
#   # => [ { league: "USTA", partners: [ Row, … ], games_partial: false }, … ]
class PartnerRecords
  LEAGUE_ORDER = %w[USTA Del-Tri Bux-Mont Inter-Club].freeze

  Row = Struct.new(:name, :user_id, :won, :lost, :games_won, :games_lost,
                   :games_lines, :last_played, keyword_init: true) do
    def total = won + lost
    def games? = games_lines.positive?
  end

  def initialize(record)
    @record = record
  end

  def leagues
    @leagues ||= begin
      doubles = @record.entries.reject(&:singles).select { |e| e.partners.any? }
      ids = partner_ids(doubles)

      doubles.group_by { |e| e.league_group.presence || PlayerRecord.group_for(e.league) }.map do |league, list|
        rows = {}
        # Court Report lines first, so a partner shows with the Court Report
        # spelling ("JoAnne") rather than the league site's ("Joanne").
        list.sort_by { |e| e.source == :court_report ? 0 : 1 }.each do |e|
          e.partners.each do |name|
            key = self.class.key(name)
            id, cr_name = ids[key]
            row = rows[key] ||= Row.new(name: cr_name || name, user_id: id, won: 0, lost: 0,
                                        games_won: 0, games_lost: 0, games_lines: 0)
            row.won += 1 if e.won?
            row.lost += 1 if e.lost?
            if e.games_won && e.games_lost
              row.games_won += e.games_won
              row.games_lost += e.games_lost
              row.games_lines += 1
            end
            row.last_played = e.date if e.date && (row.last_played.nil? || e.date > row.last_played)
          end
        end
        # Most recent partner first, then most matches together: a plain
        # timeline, not a ranking.
        partners = rows.values.sort_by { |r| [ -(r.last_played&.jd || 0), -r.total, r.name.to_s.downcase ] }
        { league: league, partners: partners, games_partial: partners.any? { |r| r.games_lines < r.total } }
      end.sort_by { |l| [ LEAGUE_ORDER.index(l[:league]) || LEAGUE_ORDER.size, l[:league].to_s ] }
    end
  end

  def any? = leagues.any?

  # Partners are grouped by person, not spelling: case, spacing and accents
  # are ignored ("Joanne Steinberg" = "JoAnne Steinberg").
  def self.key(name)
    name.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.squish
  end

  private

  # { name key => [ Court Report id, Court Report spelling ] } for each
  # partner, so the name links to their page and reads the same in every
  # league. Court Report lines carry the ids; league-site names are looked up.
  def partner_ids(entries)
    ids = {}
    entries.each do |e|
      Array(e.player_ids).each { |p| ids[self.class.key(p[:name])] ||= [ p[:id], p[:name] ] }
    end
    missing = entries.flat_map(&:partners).map { |n| self.class.key(n) }.uniq - ids.keys
    if missing.any?
      # Only when exactly one Court Report player has that name: never link
      # a namesake (the wrong-"Diane Walsh" lesson, Nov 24 2026).
      User.where("LOWER(name) IN (?)", missing).to_a.group_by { |u| self.class.key(u.name) }.each do |key, users|
        ids[key] ||= [ users.first.id, users.first.name ] if users.size == 1
      end
    end
    ids.delete(self.class.key(@record.user.name))
    ids
  end
end
