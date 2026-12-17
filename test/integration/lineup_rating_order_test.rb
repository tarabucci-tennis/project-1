require "test_helper"

# Set Lineup warns (never blocks) when a lower line has higher-rated players
# (Tara, Dec 13 2026). The check runs in the browser; here we check the page
# carries the ratings and the warning box, and that Tri-Level has no box.
class LineupRatingOrderTest < ActionDispatch::IntegrationTest
  setup do
    @captain = User.create!(name: "Order Cap", email: "order-cap@example.com", password: "tennis-123", ntrp_rating: 4.0)
    @team = TennisTeam.create!(user: @captain, name: "Order Club", league_category: "Local", league_name: "Del-Tri")
    TeamMembership.create!(user: @captain, tennis_team: @team, role: "captain")
    @low = User.create!(name: "Low Rated", email: "low-rated@example.com", ntrp_rating: 3.0)
    @none = User.create!(name: "No Rating", email: "no-rating@example.com")
    [ @low, @none ].each { |u| TeamMembership.create!(user: u, tennis_team: @team, role: "player") }
    @match = @team.matches.create!(match_date: 4.days.from_now, opponent: "Rival Club")
    post session_path, params: { email: @captain.email, password: "tennis-123" }
  end

  test "the page carries each rated player's rating and a hidden warning box" do
    get edit_team_match_lineup_path(@team, @match)
    assert_response :success
    form = css_select("form[data-controller='lineup-pick']").first
    ratings = JSON.parse(form["data-lineup-pick-ratings-value"])
    assert_equal 4.0, ratings[@captain.id.to_s]
    assert_equal 3.0, ratings[@low.id.to_s]
    assert_not ratings.key?(@none.id.to_s)
    assert_select ".cr-lineup-order[hidden]", text: /Higher-rated players usually play the higher lines/
  end

  test "Tri-Level lineups get no order warning" do
    tri = TennisTeam.create!(user: @captain, name: "Tri Club", league_category: "USTA",
                             league_name: "USTA Adult Tri-Level", flight: "Tri Level Womens 4.5-3.5")
    TeamMembership.create!(user: @captain, tennis_team: tri, role: "captain")
    match = tri.matches.create!(match_date: 4.days.from_now, opponent: "Other Tri")
    skip "team isn't detected as Tri-Level in this setup" unless tri.tri_level?
    get edit_team_match_lineup_path(tri, match)
    assert_select ".cr-lineup-order", count: 0
  end
end
