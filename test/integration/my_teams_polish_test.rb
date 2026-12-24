require "test_helper"

# My Teams design pass (Dec 24 2026): a long "Later" list shows 6 games plus a
# "Show N more games" button; the Upcoming tab drops the redundant Upcoming pill.
class MyTeamsPolishTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: "Polly Polish", email: "my-teams-polish@example.com", password: "tennis-123")
    team = TennisTeam.create!(name: "Shine Aces", league_category: "USTA", user: @user)
    TeamMembership.create!(user: @user, tennis_team: team, role: "player")
    10.times do |i|
      team.matches.create!(opponent: "Rival #{i}", match_date: (30 + i * 7).days.from_now)
    end
    post session_path, params: { email: @user.email, password: "tennis-123" }
  end

  test "Later shows 6 games and a button for the rest" do
    get teams_path(tab: "upcoming")
    assert_response :success
    assert_select ".cr-my-week-list .cr-later-item .cr-band-card", 6
    assert_select ".cr-my-week-list .cr-later-extra[hidden] .cr-band-card", 4
    assert_select ".cr-later-more", text: /Show 4 more games/
    assert_select ".cr-band-pill-upcoming"
  end
end
