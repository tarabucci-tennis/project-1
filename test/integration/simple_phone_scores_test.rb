require "test_helper"

# Tara (Dec 21 2026): uploading results is "really hard on a phone… I want
# simplicity all around". Players get one tap from home to their score.
class SimplePhoneScoresTest < ActionDispatch::IntegrationTest
  setup do
    @cap = User.create!(name: "Simple Cap", email: "simple-cap@example.com", password: "tennis-123")
    @amy = User.create!(name: "Amy Simple", email: "amy-simple@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @cap, name: "Simple Aces", league_category: "USTA",
                               league_name: "USTA Adult 18 & Over", line_format: "1S3D")
    TeamMembership.create!(user: @cap, tennis_team: @team, role: "captain")
    TeamMembership.create!(user: @amy, tennis_team: @team, role: "player")
    @match = @team.matches.create!(opponent: "Ball Busters", match_date: 1.day.ago.change(hour: 9))
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "My Teams shows an Add my score card for a match from yesterday" do
    sign_in(@amy)
    get teams_path
    assert_select ".cr-scores-due a[href=?]", my_line_team_match_path(@team, @match), text: "Add my score"
  end

  test "captains get Enter scores on the same card" do
    sign_in(@cap)
    get teams_path
    assert_select ".cr-scores-due a[href=?]", edit_results_team_match_path(@team, @match), text: "Enter scores"
  end

  test "no card for old matches, future matches, or teams whose scores come from the league site" do
    @match.update!(match_date: 10.days.ago)
    @team.matches.create!(opponent: "Later", match_date: 3.days.from_now)
    sign_in(@amy)
    get teams_path
    assert_select ".cr-scores-due", 0

    @match.update!(match_date: 1.day.ago.change(hour: 9))
    @team.update!(tenniscores_url: "https://deltri.tenniscores.com/?mod=x&team=y")
    get teams_path
    assert_select ".cr-scores-due", 0
  end

  test "a team score alone (USTA Team Summary) still lets a player add her line, and keeps the team result" do
    @match.update!(result: "won", score_summary: "3-1")
    assert @match.can_add_my_score?(@amy)
    sign_in(@amy)
    get teams_path
    assert_select ".cr-scores-due a", text: "Add my score"

    patch my_line_team_match_path(@team, @match), params: { line: { position: 2, set1_ours: "2", set1_theirs: "6", set2_ours: "3", set2_theirs: "6" } }
    @match.reload
    assert_equal "won", @match.result
    assert_equal "3-1", @match.score_summary
    assert @match.match_lines.find_by(position: 2).scored?
    assert_not @match.can_add_my_score?(@amy)
  end

  test "the score page has no Feedback button over Save" do
    sign_in(@amy)
    get my_line_team_match_path(@team, @match)
    assert_response :success
    assert_select ".cr-fb-dock", 0
  end
end
