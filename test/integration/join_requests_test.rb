require "test_helper"

# Find a Team asks to join; a captain approves (Tara, Nov 30 2026).
class JoinRequestsTest < ActionDispatch::IntegrationTest
  setup do
    @captain = User.create!(name: "Cap Tain", email: "jr-cap@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @captain, name: "Request Aces", league_category: "USTA", league_name: "USTA")
    TeamMembership.create!(user: @captain, tennis_team: @team, role: "captain")
    @player = User.create!(name: "Pla Yer", email: "jr-player@example.com", password: "tennis-123")
    TeamMembership.create!(user: @player, tennis_team: @team, role: "player")
    @stranger = User.create!(name: "Robert Mah", email: "jr-bot@example.com", password: "tennis-123")
  end

  def sign_in(u) = post(session_path, params: { email: u.email, password: "tennis-123" })

  test "Find a Team never shows the join link; it asks, and nothing is joined yet" do
    sign_in(@stranger)
    get find_team_path(q: "Request")
    assert_no_match(/\/join\//, response.body)
    assert_select "form[action=?]", ask_to_join_team_path(@team, q: "Request")

    post ask_to_join_team_path(@team)
    assert_redirected_to find_team_path
    assert JoinRequest.pending.exists?(user: @stranger, tennis_team: @team)
    assert_not @team.team_memberships.exists?(user: @stranger)

    get team_path(@team)
    assert_redirected_to teams_path
    get find_team_path(q: "Request")
    assert_select "span", text: "Requested"
  end

  test "a captain sees the request and approves it; a player can't" do
    req = JoinRequest.create!(user: @stranger, tennis_team: @team)

    sign_in(@player)
    get team_path(@team)
    assert_select "#join-requests", count: 0
    patch approve_join_request_path(req)
    assert req.reload.pending?

    sign_in(@captain)
    get teams_path
    assert_select ".cr-jr-banner a", text: /Request Aces \(1\)/
    get team_path(@team)
    assert_select "#join-requests .cr-jr-row", 1
    patch approve_join_request_path(req)
    assert_equal "approved", req.reload.status
    assert @team.team_memberships.active.exists?(user: @stranger)
  end

  test "declining keeps them off the team" do
    req = JoinRequest.create!(user: @stranger, tennis_team: @team)
    sign_in(@captain)
    patch decline_join_request_path(req)
    assert_equal "declined", req.reload.status
    assert_not @team.team_memberships.exists?(user: @stranger)
  end

  test "approving someone whose name matches a never-signed-in roster spot links them" do
    spot = User.create!(name: "Jody Staples")
    TeamMembership.create!(user: spot, tennis_team: @team, role: "player")
    jody = User.create!(name: "Jody Staples", email: "jody@example.com", password: "tennis-123")
    req = JoinRequest.create!(user: jody, tennis_team: @team)
    assert_equal spot, req.roster_match

    sign_in(@captain)
    patch approve_join_request_path(req)
    assert_not User.exists?(spot.id)
    assert_equal 1, @team.team_memberships.active.where(user: jody).count
  end

  test "a captain's join link still adds you right away" do
    sign_in(@stranger)
    get join_team_path(@team.ensure_join_code!)
    assert @team.team_memberships.exists?(user: @stranger)
  end
end
