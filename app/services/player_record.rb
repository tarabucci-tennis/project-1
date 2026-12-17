# One player's record: every line they played, from ONE definition, so every
# number on the profile page (Playing Stats, the per-league tables, the
# Overall table) counts the same thing.
#
# A "match" here = one line (court) the player played and that has a result:
#   1. line scores on a Court Report team (entered, uploaded or synced), plus
#   2. matches pulled from the league websites (Del-Tri / Bux-Mont /
#      Inter-Club player pages, PlayerMatch) — this is how matches on teams
#      that aren't on Court Report (subbing, another club's team) get in.
# A league-site match that is the SAME match as a Court Report line (same
# day, same league) is counted once, from the Court Report line.
#
# With team: given, only that team's Court Report lines count (league-site
# rows can't be tied to one team reliably).
class PlayerRecord
  Entry = Struct.new(:date, :league, :team_name, :singles, :position, :result,
                     :partners, :opponent, :opponents, :score, :source, :match_id, :player_ids,
                     :usta, :team_id, :league_group, :games_won, :games_lost, keyword_init: true) do
    def won? = result == "win"
    def lost? = result == "loss"
    def year = date&.year
    def line_label = position ? "#{position}#{singles ? 'S' : 'D'}" : nil
  end

  attr_reader :user, :team, :league

  # league: one league group ("USTA", "Del-Tri", "Bux-Mont", "Inter-Club") for the
  # profile's per-league view (Tara, Dec 13 2026). Applied after Court Report
  # lines and league-site rows are paired, so nothing is counted twice.
  def initialize(user, team: nil, league: nil)
    @user = user
    @team = team
    @league = league.presence
  end

  def entries
    @entries ||= begin
      all = (court_report_entries + league_site_entries).sort_by { |e| e.date || Date.new(0) }
      league ? all.select { |e| e.league_group == league } : all
    end
  end

  # League groups this player has any match in, most matches first.
  def self.league_groups(user)
    new(user).entries.map(&:league_group).compact.tally.sort_by { |g, n| [ -n, g ] }.map(&:first)
  end

  def court_report_entries
    @court_report_entries ||= begin
      lines = MatchLine.joins(:match_line_players)
                       .where(match_line_players: { user_id: user.id })
                       .where(result: %w[win loss])
                       .includes({ match: :tennis_team }, match_line_players: :user)
                       .distinct
      lines = lines.joins(:match).where(matches: { tennis_team_id: team.id }) if team
      lines.filter_map do |line|
        match = line.match
        next unless match&.match_date && match.tennis_team

        players = line.match_line_players.map(&:user).compact
        Entry.new(
          date: match.match_date.to_date, league: match.tennis_team.league_label,
          team_name: match.tennis_team.name, singles: line.line_type == "singles",
          position: line.position, result: line.result,
          partners: players.reject { |u| u.id == user.id }.map(&:name),
          opponent: match.opponent, opponents: line.opponents, score: line.score_display, source: :court_report,
          match_id: match.id, player_ids: players.map { |u| { id: u.id, name: u.name } },
          usta: match.tennis_team.league_group == "USTA",
          team_id: match.tennis_team.id,
          league_group: self.class.group_for(match.tennis_team.league_group),
          games_won: (line.games_total[0] if line.set_games.any?),
          games_lost: (line.games_total[1] if line.set_games.any?)
        )
      end
    end
  end

  # League-site rows not already counted from a Court Report line.
  def league_site_entries
    return [] if team

    @league_site_entries ||= paired_league_site_rows[:kept].map do |pm, date|
      Entry.new(
        date: date, league: pm.league.presence || "Other",
        team_name: [ pm.league, pm.division ].compact_blank.join(" · ").presence, singles: pm.source == UstaPlayerResultsImport::SOURCE && pm.line_label.to_s.end_with?("S"),
        position: pm.line_label.to_s[/\d+/]&.to_i, result: pm.result,
        partners: [ pm.partner ].compact_blank, opponent: pm.match_label, opponents: pm.opponents,
        score: pm.score, source: :league_site, match_id: nil,
        player_ids: [ { id: user.id, name: user.name } ],
        league_group: self.class.group_for(pm.league), **self.class.games_from_score(pm)
      )
    end
  end

  # One name per league, so stats are never blended across leagues (Tara,
  # Dec 8 2026): "USTA", "Del-Tri", "Bux-Mont", "Inter-Club", else the name.
  # Court Report teams pass their league_group ("Cup" = Inter-Club); league-site
  # rows pass their saved league name.
  def self.group_for(name)
    n = name.to_s
    return "Other" if n.blank?
    return "USTA" if n.match?(/usta/i)
    return "Del-Tri" if n.match?(/del-?\s*tri/i)
    return "Bux-Mont" if n.match?(/bux-?\s*mont/i)
    return "Inter-Club" if n.match?(/\A(cup|inter-?\s*club)/i)
    n
  end

  # Games won / lost from a league-site row's score text. A player's own
  # TennisLink file prints the WINNER's games first ("7-5, 6-1"); the
  # Tenniscores player pages print hers first ("6-4 3-6").
  # { games_won: nil, games_lost: nil } when the row has no set scores.
  def self.games_from_score(pm)
    sets = pm.score.to_s.scan(/(\d{1,2})-(\d{1,2})/).map { |a, b| [ a.to_i, b.to_i ] }
    return { games_won: nil, games_lost: nil } if sets.empty?

    first, second = sets.transpose.map(&:sum)
    winner_first = pm.source == UstaPlayerResultsImport::SOURCE
    if winner_first && pm.result == "loss"
      { games_won: second, games_lost: first }
    else
      { games_won: first, games_lost: second }
    end
  end

  # Ids of the league-site rows that are the same match as a Court Report
  # line, so League Match History can say which ones are counted from there.
  def duplicate_player_match_ids
    paired_league_site_rows[:duplicate_ids]
  end

  # Pairs each league-site row with the Court Report line for the same
  # FIXTURE: same day, and a match label ("Philadelphia Country #2 vs
  # Laurel Creek #1") naming that line's team or opponent (same league when
  # the row has no label).
  # Each Court Report line can absorb one league-site row.
  def paired_league_site_rows
    @paired_league_site_rows ||= begin
      open_lines = court_report_entries.dup
      kept = []
      duplicate_ids = []
      user.player_matches.where(result: %w[win loss]).order(:played_on, :id).each do |pm|
        date = self.class.played_date(pm)
        twin = open_lines.index { |e| self.class.same_fixture?(e, pm, date) }
        if twin
          open_lines.delete_at(twin)
          duplicate_ids << pm.id
        else
          kept << [ pm, date ]
        end
      end
      { kept: kept, duplicate_ids: duplicate_ids }
    end
  end

  # A played match is never in the future: rows saved by the old year guess
  # (spring Inter-Club filed under next year) are read a year earlier.
  def self.played_date(pm)
    date = pm.played_on
    return nil unless date
    date > PlayClock.today ? date.prev_year : date
  end

  def self.same_fixture?(entry, pm, date)
    return false unless entry.date && date && entry.date == date
    # A player's own TennisLink file (UstaPlayerResultsImport) names no
    # teams: the same day on a Court Report USTA team is the same match.
    return entry.usta == true if pm.source == UstaPlayerResultsImport::SOURCE

    label = norm(pm.match_label)
    # No fixture label on the row: fall back to same day + same league.
    return norm(entry.league) == norm(pm.league) if label.blank?

    [ entry.team_name, entry.opponent ].any? { |n| (k = norm(n)).present? && label.include?(k) }
  end

  # "Philadelphia Country #2" and "Philadelphia Country 2" compare equal.
  def self.norm(str)
    str.to_s.downcase.gsub(/[^a-z0-9]+/, "")
  end

  # Small stats card for every player on one team's roster (Tara, Dec 8
  # 2026: hover / tap a roster name for a quick look, tap through for the
  # full profile). Same lines as the profile's "Stats for <team>" view
  # (PlayerRecord.new(user, team:)), so the two always agree.
  # { user_id => { won:, lost:, total:, pct:, usual_line:, recent: [Entry, …] } }
  def self.team_cards(team, user_ids)
    return {} if user_ids.empty?

    lines = MatchLine.joins(:match, :match_line_players)
                     .where(matches: { tennis_team_id: team.id })
                     .where(match_line_players: { user_id: user_ids })
                     .where(result: %w[win loss])
                     .where.not(matches: { match_date: nil })
                     .includes(:match, :match_line_players)
                     .distinct
    by_user = Hash.new { |h, k| h[k] = [] }
    lines.each do |line|
      line.match_line_players.each do |mlp|
        next unless user_ids.include?(mlp.user_id)

        by_user[mlp.user_id] << Entry.new(
          date: line.match.match_date.to_date, singles: line.line_type == "singles",
          position: line.position, result: line.result, opponent: line.match.opponent,
          score: line.score_display, match_id: line.match_id
        )
      end
    end

    by_user.transform_values do |list|
      list = list.uniq { |e| [ e.match_id, e.line_label ] }
      t = tally(list)
      usual = list.filter_map(&:line_label).tally.max_by { |label, n| [ n, label ] }&.first
      t.merge(pct: t[:total].zero? ? 0 : (t[:won].to_f / t[:total] * 100).round(0),
              usual_line: usual,
              recent: list.sort_by { |e| e.date }.last(3).reverse)
    end
  end

  # { won:, lost:, total: } over a set of entries.
  def self.tally(list)
    won = list.count(&:won?)
    lost = list.count(&:lost?)
    { won: won, lost: lost, total: won + lost }
  end

  # Matches / won / lost per year, all leagues together.
  def by_year
    entries.group_by(&:year).compact.transform_values { |list| self.class.tally(list) }
  end

  # { league => { year => { matches:, won:, lost: } } }
  def by_league_year
    entries.group_by(&:league).transform_values do |list|
      list.group_by(&:year).transform_values do |l|
        t = self.class.tally(l)
        { matches: t[:total], won: t[:won], lost: t[:lost] }
      end
    end
  end
end
