require "test_helper"

# Match page design pass (Dec 24 2026): the opponent is the page title in one
# header card with the actions in one row; the lineup card has its own title
# with Share lineup; Time hides when every line starts at the match time.
class MatchPageDesignTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: "Cap Design", email: "match-design@example.com", password: "tennis-123")
    @team = TennisTeam.create!(name: "Design Aces", league_category: "USTA", user: @user)
    TeamMembership.create!(user: @user, tennis_team: @team, role: "captain")
    @match = @team.matches.create!(opponent: "Net Ninjas", match_date: 10.days.from_now.change(hour: 10, min: 30))
    lineup = @match.create_lineup!(published: true, published_at: Time.current)
    lineup.lineup_slots.create!(position: 1, line_type: "singles", user: @user, confirmation: "confirmed")
    post session_path, params: { email: @user.email, password: "tennis-123" }
  end

  test "header card, one action row, lineup title, no Time column for one start time" do
    get team_match_path(@team, @match)
    assert_response :success
    assert_select ".cr-mh h1.cr-mh-title", text: /Net Ninjas/
    assert_select ".cr-mh-actions .cr-set-lineup-btn", 1
    assert_select ".cr-mh-actions .cr-mh-icons .cr-cal-btn"
    assert_select ".cr-lineup-table.cr-lineup-no-time .cr-lineup-table-title", text: /Lineup/
  end
end
