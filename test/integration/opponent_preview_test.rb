require "test_helper"

# "Preview the other team" (Tara, Dec 13 2026): before a match, the other
# team's players with their level, record, last 5, usual partners and line,
# from scores already on Court Report. Facts only, no odds.
class OpponentPreviewTest < ActionDispatch::IntegrationTest
  setup do
    @me = User.create!(name: "Prev Player", email: "prev@example.com", password: "tennis-123")
    @mate = User.create!(name: "Prev Mate", email: "prev-mate@example.com")
    User.create!(name: "Ann Smash", email: "ann-smash@example.com", ntrp_rating: 4.0)
    @team = TennisTeam.create!(user: @me, name: "Prev Aces", league_category: "USTA", rating: 4.0)
    TeamMembership.create!(user: @me, tennis_team: @team, role: "player")

    # Two past meetings with Net Ninjas, both with the opponents' names typed.
    [ [ "2026-09-09", "win", "Ann Smash / Bea Lob" ], [ "2026-10-07", "loss", "Ann Smash / Cara Drop" ] ].each do |d, res, opp|
      m = @team.matches.create!(match_date: Time.zone.parse("#{d} 10:00"), opponent: "Net Ninjas", result: res, score_summary: res == "win" ? "3-2" : "2-3")
      line = m.match_lines.create!(line_type: "doubles", position: 2, result: res, set1_score: res == "win" ? "6-3" : "3-6", opponents: opp)
      line.match_line_players.create!(user: @me)
      line.match_line_players.create!(user: @mate)
    end
    @upcoming = @team.matches.create!(match_date: 10.days.from_now, opponent: "Net Ninjas")
    @unknown = @team.matches.create!(match_date: 17.days.from_now, opponent: "Brand New Club")
    post session_path, params: { email: @me.email, password: "tennis-123" }
  end

  test "shows the other team's players with level, record, last 5, partners and usual line" do
    get preview_team_match_path(@team, @upcoming)
    assert_response :success
    assert_select "h1", text: "Net Ninjas"
    assert_select ".cr-op-row .cr-op-name", count: 3
    # Ann played both lines: seen most recently, so first; 1-1 from her side.
    assert_select ".cr-op-row:nth-child(2) .cr-op-name", text: "Ann Smash"
    assert_select ".cr-op-row:nth-child(2) .cr-op-level", text: "USTA 4.0"
    assert_select ".cr-op-row:nth-child(2) .cr-op-record", text: "1–1"
    assert_select ".cr-op-row:nth-child(2) .cr-rp-form-dot", count: 2
    assert_select ".cr-op-row:nth-child(2) .cr-op-partner", count: 2
    assert_select ".cr-op-row:nth-child(2)", text: /Doubles 2/
    assert_select ".cr-op-level", text: "Level not on file"
    # Past meetings: 1-1, both listed.
    assert_select ".cr-op-fact-val", text: "1–1"
    assert_select ".cr-op-meeting", count: 2
    # Facts only: no odds.
    assert_no_match(/chance|odds|predict(ed|s)? (to )?win/i, response.body.gsub("not predictions", ""))
  end

  test "an opponent with nothing on file says so instead of an empty table" do
    get preview_team_match_path(@team, @unknown)
    assert_response :success
    assert_select ".cr-op-empty", text: /don't know Brand New Club's players yet/
    assert_select ".cr-op-fact-none", text: "Not on file"
    assert_select ".cr-op-fact-none", text: "None yet"
  end

  test "the match page and the schedule link to the preview" do
    get team_match_path(@team, @upcoming)
    assert_select "a[href=?]", preview_team_match_path(@team, @upcoming), text: /Preview Net Ninjas/

    get team_path(@team)
    assert_select "a[href=?]", preview_team_match_path(@team, @upcoming)
  end

  test "people not on the team can't open it" do
    stranger = User.create!(name: "Prev Stranger", email: "prev-stranger@example.com", password: "tennis-123")
    delete session_path rescue nil
    post session_path, params: { email: stranger.email, password: "tennis-123" }
    get preview_team_match_path(@team, @upcoming)
    assert_redirected_to teams_path
  end

  test "another league's lines don't leak into the record" do
    cup = TennisTeam.create!(user: @me, name: "Prev Cup", league_category: "Inter-Club")
    m = cup.matches.create!(match_date: Time.zone.parse("2026-08-01 10:00"), opponent: "Somebody", result: "win")
    m.match_lines.create!(line_type: "doubles", position: 1, result: "win", set1_score: "6-0", opponents: "Ann Smash / Zed Zero")

    get preview_team_match_path(@team, @upcoming)
    assert_select ".cr-op-row:nth-child(2) .cr-op-record", text: "1–1"
  end

  test "league-site teams also load their posted roster, and records use that league's scores" do
    local = TennisTeam.create!(user: @me, name: "Prev Locals", league_category: "Local")
    TeamMembership.create!(user: @me, tennis_team: local, role: "player")
    local.division_teams.create!(name: "Frog Pond", position: 2, wins: 5, losses: 1, points: 34,
                                 source_url: "https://buxmont.tenniscores.com/?team=frog")
    past = local.matches.create!(match_date: Time.zone.parse("2026-11-02 10:00"), opponent: "Frog Pond", result: "loss")
    past.match_lines.create!(line_type: "doubles", position: 1, result: "loss", set1_score: "4-6", opponents: "Ann Smash / Dee Volley")
    nxt = local.matches.create!(match_date: 5.days.from_now, opponent: "Frog Pond")

    get preview_team_match_path(local, nxt)
    assert_response :success
    assert_select ".cr-op-fact-val", text: "#2"
    assert_select ".cr-op-roster[data-url]"
    # Ann's record here is her Local-league line only (a win for her), not her USTA lines.
    ann = css_select(".cr-op-row").detect { |r| r.at_css(".cr-op-name")&.text == "Ann Smash" }
    assert_equal "1–0", ann.at_css(".cr-op-record").text
  end
end
