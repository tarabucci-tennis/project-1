# A player's own TennisLink "Individual Player Record" upload also fills in
# HER line on her Court Report team's match (Tara, Dec 8 2026: player stats
# on the team page stayed empty because they only count line scores, and a
# player's upload only reached her profile).
#
# For each match in the file:
#   * the team  — one of her USTA teams on Court Report with a match that day
#                 (exactly one, or nothing is touched)
#   * the line  — "#2 Doubles" on a 1S + 4D team is line position 3, the same
#                 numbering the Scorecard upload uses; on a Tri-Level team the
#                 line is picked by level ("4.0" = the 4.0 line)
#   * only when that line has NO result yet: a line already scored (typed in,
#     synced or from a Scorecard) is never changed
#   * players   — her, and her partner matched to a teammate by name (else
#     anyone with that exact name, else a plain account with no email, as
#     the Scorecard upload does)
#
# The match's team score is not changed: one player's file only knows her own
# line. The Team Summary / Scorecard uploads set the team result.
class UstaPlayerLineFill
  def initialize(user, result)
    @user = user
    @result = result
  end

  def self.call(user, result)
    new(user, result).call
  end

  # Returns how many lines were filled.
  def call
    teams = @user.member_teams.select { |t| t.league_category == "USTA" }
    return 0 if teams.empty?

    filled = 0
    @result.leagues.each do |league|
      league.matches.each do |m|
        next if m.date.nil? || m.position.to_i.zero?

        filled += 1 if fill(teams, m)
      end
    end
    RatingCalculator.recompute! if filled.positive?
    filled
  end

  private

  def fill(teams, m)
    candidates = teams.flat_map do |t|
      t.matches.select { |match| match.match_date&.to_date == m.date }.map { |match| [ t, match ] }
    end
    return false unless candidates.one?

    team, match = candidates.first
    position = position_for(team, m)
    return false unless position

    line = match.match_lines.find_or_initialize_by(position: position)
    return false if line.result.present?

    sets = m.set_scores + [ nil, nil, nil ]
    line.update!(line_type: m.line_type, result: m.won ? "win" : "loss",
                 set1_score: sets[0], set2_score: sets[1], set3_score: sets[2],
                 opponents: m.opponents.join(" / ").presence)
    line.match_line_players.destroy_all
    people(team, m).each { |u| line.match_line_players.create!(user: u) }
    true
  end

  # Same numbering as UstaScorecardImport: singles first, then doubles.
  def position_for(team, m)
    if team.tri_level?
      idx = team.tri_levels.index(m.level.to_s)
      return idx && idx + 1
    end

    return m.position if m.line_type == "singles"

    m.position + team.lineup_slot_plan.keys.count { |(type, _)| type == "singles" }
  end

  def people(team, m)
    partners = m.our_players.reject { |n| UstaPlayerResultsImport.same_person?(n, @result.player_name) }
    [ @user ] + partners.map { |name| person(team, name) }
  end

  def person(team, name)
    key = name.to_s.strip.downcase
    team.members.detect { |u| u.name.to_s.strip.downcase == key } ||
      (alike = team.members.select { |u| UstaPlayerResultsImport.same_person?(u.name, name) }).one? && alike.first ||
      User.where("LOWER(name) = ?", key).first ||
      User.create!(name: name.strip)
  end
end
