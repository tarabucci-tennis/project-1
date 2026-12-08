require "test_helper"

# Player stats moved off the team page onto the profile (Tara, Dec 8 2026):
# the roster shows each player's line record for the team, a small stats card
# on hover / tap, and "See full stats" opens the profile on that team.
class RosterStatsCardTest < ActionDispatch::IntegrationTest
  setup do
    @cap = User.create!(name: "RS Cap", email: "rs-cap@example.com", password: "tennis-123", ntrp_rating: 4.0)
    @amy = User.create!(name: "RS Amy", email: "rs-amy@example.com", password: "tennis-123")
    @new = User.create!(name: "RS New", email: "rs-new@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @cap, name: "RS Aces", league_category: "USTA")
    @other = TennisTeam.create!(user: @cap, name: "RS Other", league_category: "USTA")
    [ @cap, @amy, @new ].each { |u| TeamMembership.create!(user: u, tennis_team: @team, role: u == @cap ? "captain" : "player") }
    TeamMembership.create!(user: @cap, tennis_team: @other, role: "player")

    line(@team, "Ball Busters", 10.days.ago, 2, "win")
    line(@team, "Love Hurts", 5.days.ago, 2, "loss")
    line(@team, "Unmatchables", 2.days.ago, 1, "win")
    line(@other, "Elsewhere", 3.days.ago, 1, "loss") # other team: not counted here
    post session_path, params: { email: @cap.email, password: "tennis-123" }
  end

  def line(team, opponent, date, position, result)
    match = team.matches.create!(opponent: opponent, match_date: date, result: result)
    l = match.match_lines.create!(line_type: "doubles", position: position, result: result, set1_score: "6-3")
    l.match_line_players.create!(user: @cap)
    l.match_line_players.create!(user: @amy) if team == @team
  end

  test "team_cards counts only this team's lines" do
    cards = PlayerRecord.team_cards(@team, [ @cap.id, @amy.id, @new.id ])
    c = cards[@cap.id]
    assert_equal [ 2, 1, 3, 67 ], c.values_at(:won, :lost, :total, :pct)
    assert_equal "2D", c[:usual_line]
    assert_equal %w[Unmatchables Love\ Hurts Ball\ Busters], c[:recent].map(&:opponent)
    assert_nil cards[@new.id]
  end

  test "roster card agrees with the profile's team view" do
    cards = PlayerRecord.team_cards(@team, [ @cap.id ])
    profile = PlayerRecord.tally(PlayerRecord.new(@cap, team: @team).entries)
    assert_equal profile[:won], cards[@cap.id][:won]
    assert_equal profile[:lost], cards[@cap.id][:lost]
  end

  test "roster shows the record, the card, and links to the team-scoped profile" do
    get team_path(@team)
    assert_response :success
    assert_select ".cr-subtab", text: /Player stats/i, count: 0
    full = player_path(@amy, team: @team.id)
    assert_select ".cr-roster-row .cr-roster-record", text: "2–1", count: 2
    assert_select ".cr-peek-wrap[data-controller=player-peek] a.cr-roster-name[href='#{full}']", text: "RS Amy"
    assert_select ".cr-peek a.cr-peek-btn[href='#{full}']", text: "See full stats"
    assert_select ".cr-peek .cr-peek-chip.is-win", minimum: 1
    assert_select ".cr-peek .cr-peek-empty", text: /No scored matches for RS Aces yet/
  end

  test "a team-scoped profile link opens on that team" do
    get player_path(@amy, team: @team.id)
    assert_response :success
    assert_match "RS Aces", response.body
  end
end
