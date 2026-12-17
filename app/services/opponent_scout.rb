# The "Preview the other team" page (Tara, Dec 13 2026): before a match, who
# the other team plays, from data already on Court Report. Facts only, never
# odds (Tara: predictions wait until there's more data).
#
# Who's on the other team = every name typed (or uploaded from a TennisLink
# Scorecard) as an OPPONENT on a scored line against a team with this name,
# on any Court Report team in the same league group (USTA, Del-Tri, Cup…).
#
# Each player's record, last 5, usual partners and usual line come from that
# league's lines only (Tara wants stats split per league, not blended):
#   USTA   → RatingsHistory.lines (TennisLink uploads + Court Report scores)
#   others → Court Report line scores in that league group.
# Level = the person's official USTA rating, when someone with that exact
# name is on Court Report with one; otherwise "not on file".
class OpponentScout
  Meeting = Struct.new(:match, :team, keyword_init: true)

  Partner = Struct.new(:name, :lines, :wins, :losses, keyword_init: true)

  Player = Struct.new(:name, :level, :wins, :losses, :results, :partners, :usual_line,
                      :usual_line_count, :lines_vs_us, :last_vs_us, keyword_init: true) do
    def lines = wins + losses

    # Oldest → newest, at most 5.
    def last5 = results.last(5)
  end

  # Line rows from Court Report scores, shaped like UstaLine (RatedLine).
  class AppLine
    include RatedLine
    attr_reader :match_date, :match_type, :winners, :losers, :score

    def initialize(match_date:, match_type:, winners:, losers:, score: "")
      @match_date, @match_type, @winners, @losers, @score = match_date, match_type, winners, losers, score
    end
  end

  attr_reader :team, :opponent

  def initialize(team, opponent)
    @team = team
    @opponent = opponent.to_s.squish
  end

  def self.key(name)
    name.to_s.downcase.gsub(/[^a-z0-9#]+/, " ").squish
  end

  def usta?
    team.league_group == "USTA"
  end

  # Where each record comes from, in plain words (shown under the table).
  def source_note
    if usta?
      "Records count USTA lines on Court Report: TennisLink uploads plus scores typed here."
    else
      "Records count #{team.league_group} lines scored on Court Report."
    end
  end

  # The other team's row in this team's standings, if we have one.
  def standing
    @standing ||= team.division_teams.detect { |dt| self.class.key(dt.name) == opp_key }
  end

  # Earlier matches between a Court Report team in this league and this
  # opponent that have a result, newest first.
  def meetings
    @meetings ||= opponent_matches.select { |m| m.result.present? }
                                  .sort_by(&:match_date).reverse
                                  .map { |m| Meeting.new(match: m, team: m.tennis_team) }
  end

  # Players we've seen on the other team: most recently seen first, then most
  # lines against us.
  def players
    @players ||= begin
      seen = {}
      opponent_lines.each do |ml|
        date = ml.match.match_date.to_date
        ml.opponent_names.each do |raw|
          name = RatedLine.clean_name(raw)
          next unless name
          k = name.downcase
          s = (seen[k] ||= { name: name, count: 0, last: date })
          s[:count] += 1
          s[:last] = date if date > s[:last]
        end
      end

      levels = official_levels(seen.keys)
      seen.values.map { |s| build_player(s, levels[s[:name].downcase]) }
          .sort_by { |p| [ -(p.last_vs_us&.jd || 0), -p.lines_vs_us, p.name.downcase ] }
    end
  end

  private

  def opp_key
    @opp_key ||= self.class.key(opponent)
  end

  def league_teams
    @league_teams ||= TennisTeam.all.select { |t| t.league_group == team.league_group }
  end

  def opponent_matches
    @opponent_matches ||= Match.where(tennis_team_id: league_teams.map(&:id))
                               .where.not(opponent: [ nil, "" ])
                               .includes(:tennis_team)
                               .select { |m| self.class.key(m.opponent) == opp_key }
  end

  # Scored lines against this opponent that name at least one of their players.
  def opponent_lines
    @opponent_lines ||= MatchLine.where(match_id: opponent_matches.map(&:id), result: %w[win loss])
                                 .where.not(opponents: [ nil, "" ])
                                 .includes(match: :tennis_team)
                                 .to_a
  end

  def build_player(seen, level)
    entries = (entries_by_key[seen[:name].downcase] || []).sort_by { |e| e.match_date || Date.new(1900) }
    wins = entries.count(&:won)
    partners = entries.filter_map { |e| e.partner && [ e.partner, e.won ] }
                      .group_by { |n, _| n.downcase }
                      .map { |_, rows| Partner.new(name: rows.first[0], lines: rows.size, wins: rows.count { |_, w| w }, losses: rows.count { |_, w| !w }) }
                      .sort_by { |p| [ -p.lines, p.name.downcase ] }
                      .first(2)
    usual = entries.map { |e| line_name(e.match_type) }.compact.tally.max_by { |label, n| [ n, label ] }

    Player.new(
      name: seen[:name], level: level,
      wins: wins, losses: entries.size - wins,
      results: entries.map { |e| e.won ? "W" : "L" },
      partners: partners,
      usual_line: usual&.first, usual_line_count: usual&.last.to_i,
      lines_vs_us: seen[:count], last_vs_us: seen[:last]
    )
  end

  # "#2 Doubles" (how TennisLink writes it) → "Doubles 2".
  def line_name(match_type)
    t = match_type.to_s.squish
    return nil if t.blank?
    m = t.match(/\A#(\d+)\s+(singles|doubles)\z/i)
    m ? "#{m[2].capitalize} #{m[1]}" : t
  end

  # name key → [RatedLine::Entry], from this league's lines, built once.
  def entries_by_key
    @entries_by_key ||= begin
      index = Hash.new { |h, k| h[k] = [] }
      league_lines.each do |line|
        line.players.each do |name|
          entry = line.entry_for(name)
          index[name.downcase] << entry if entry
        end
      end
      index
    end
  end

  def league_lines
    usta? ? RatingsHistory.lines : app_lines
  end

  # Court Report scores in this league group, both sides named.
  def app_lines
    match_ids = Match.where(tennis_team_id: league_teams.map(&:id)).pluck(:id)
    rows = MatchLine.where(match_id: match_ids, result: %w[win loss])
                    .includes(match: :tennis_team, match_line_players: :user)
                    .to_a
    singles = MatchLine.where(match_id: rows.map(&:match_id).uniq, line_type: "singles").group(:match_id).count
    rows.filter_map do |ml|
      ours = ml.our_player_names
      theirs = ml.opponent_names
      next if ours.empty? && theirs.empty?
      won = ml.won?
      AppLine.new(
        match_date: ml.match.match_date.to_date,
        match_type: app_line_label(ml, singles.fetch(ml.match_id, 0)),
        winners: won ? ours : theirs,
        losers: won ? theirs : ours
      )
    end
  end

  # Same labels as the scoresheet ("Doubles 2", Tri-Level "4.0 Doubles"),
  # without a database query per line.
  def app_line_label(ml, singles_count)
    return "Singles #{ml.position}" if ml.line_type == "singles"
    n = ml.position - singles_count
    n = ml.position if n < 1
    level = ml.match.tennis_team.doubles_line_level(n)
    level ? "#{level} Doubles" : "Doubles #{n}"
  end

  # Official USTA rating for names that match one Court Report person exactly.
  def official_levels(keys)
    return {} if keys.empty?
    User.where("LOWER(TRIM(name)) IN (?)", keys).where.not(ntrp_rating: nil)
        .group_by { |u| u.name.downcase.squish }
        .select { |_, us| us.size == 1 }
        .transform_values { |us| format("%.1f", us.first.ntrp_rating) }
  end
end
