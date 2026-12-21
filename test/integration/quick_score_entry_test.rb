require "test_helper"

# Tara (Dec 8 2026): "players aren't going to use this if it's not easy".
# Any teammate adds her own line's score on a phone, lineup posted or not.
class QuickScoreEntryTest < ActionDispatch::IntegrationTest
  setup do
    @cap = User.create!(name: "Quick Cap", email: "quick-cap@example.com", password: "tennis-123")
    @amy = User.create!(name: "Amy Quick", email: "amy-quick@example.com", password: "tennis-123")
    @bea = User.create!(name: "Bea Quick", email: "bea-quick@example.com", password: "tennis-123")
    @cat = User.create!(name: "Cat Quick", email: "cat-quick@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @cap, name: "Quick Aces", league_category: "USTA",
                               league_name: "USTA Adult 18 & Over", line_format: "1S3D")
    TeamMembership.create!(user: @cap, tennis_team: @team, role: "captain")
    [ @amy, @bea, @cat ].each { |u| TeamMembership.create!(user: u, tennis_team: @team, role: "player") }
    @match = @team.matches.create!(opponent: "Ball Busters", match_date: 1.day.ago)
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "no lineup posted: a player picks her line and saves her score" do
    sign_in(@amy)
    assert @match.can_add_my_score?(@amy)
    get team_match_path(@team, @match)
    assert_select "a.cr-match-scores-btn[href=?]", my_line_team_match_path(@team, @match)

    get my_line_team_match_path(@team, @match)
    assert_response :success
    assert_select "input[name='line[position]']", 4
    assert_select ".cr-ml-pick-opt span", text: "Doubles 2"

    patch my_line_team_match_path(@team, @match), params: { line: {
      position: 3, set1_ours: "6", set1_theirs: "3", set2_ours: "6", set2_theirs: "2", partner_id: @bea.id } }
    assert_redirected_to team_match_path(@team, @match)
    line = @match.match_lines.find_by(position: 3)
    assert_equal "win", line.result
    assert_equal [ @amy.id, @bea.id ].sort, line.match_line_players.pluck(:user_id).sort
    assert_nil @match.reload.result, "team result waits for every line"

    # Her partner now edits the same line; Amy can't add a second line.
    assert_not @match.reload.can_add_my_score?(@amy)
    assert @match.can_add_my_score?(@cat)
  end

  test "a taken line can't be claimed twice" do
    sign_in(@amy)
    get my_line_team_match_path(@team, @match)
    patch my_line_team_match_path(@team, @match), params: { line: { position: 1, set1_ours: "6", set1_theirs: "0", set2_ours: "6", set2_theirs: "0" } }
    sign_in(@cat)
    patch my_line_team_match_path(@team, @match), params: { line: { position: 1, set1_ours: "0", set1_theirs: "6", set2_ours: "0", set2_theirs: "6" } }
    assert_redirected_to my_line_team_match_path(@team, @match)
    assert_equal "win", @match.match_lines.find_by(position: 1).result
    assert_equal [ @amy.id ], @match.match_lines.find_by(position: 1).match_line_players.pluck(:user_id)
  end

  test "not before the match day, and not once the team result and every line are in" do
    future = @team.matches.create!(opponent: "Later", match_date: 3.days.from_now)
    assert_not future.can_add_my_score?(@amy)
    sign_in(@amy)
    get my_line_team_match_path(@team, future)
    assert_redirected_to team_match_path(@team, future)

    # A team score alone (USTA Team Summary) keeps it open (Dec 21 2026).
    @match.update!(result: "win")
    assert @match.can_add_my_score?(@amy)
    %w[singles doubles doubles doubles].each_with_index do |t, i|
      MatchLine.create!(match: @match, line_type: t, position: i + 1, result: "won", set1_score: "6-0", set2_score: "6-0")
    end
    assert_not @match.reload.can_add_my_score?(@amy)
  end

  test "team schedule shows Add my score to a player with no lineup" do
    sign_in(@cat)
    get team_path(@team)
    assert_select "a[href=?]", my_line_team_match_path(@team, @match), text: "Add my score"
  end
end
