require "test_helper"

# Kiss My Ace opened on the finished Spring season with no way to reach
# Winter (Tara, Dec 8 2026). Each season is its own team record, linked by
# next_season_team: the team page and its Schedule open on the newest season,
# and a season switch reaches the older one. Nothing is hidden or changed.
class TeamSeasonSwitchTest < ActionDispatch::IntegrationTest
  setup do
    @tara = User.create!(name: "Tara Test", email: "season-tara@example.com", password: "tennis-123")
    @winter = TennisTeam.create!(user: @tara, name: "Kiss My Ace Winter", league_category: "USTA",
                                 league_name: "USTA", season_name: "Winter 2026-27")
    @spring = TennisTeam.create!(user: @tara, name: "Kiss My Ace", league_category: "USTA",
                                 league_name: "USTA", season_name: "Spring 2026", next_season_team: @winter)
    TeamMembership.create!(user: @tara, tennis_team: @spring, role: "player", archived_season: "Spring 2026")
    TeamMembership.create!(user: @tara, tennis_team: @winter, role: "player")
    @spring.matches.create!(match_date: Time.zone.local(2026, 4, 14, 18), opponent: "Kinetix Deuces Wild",
                            result: "win", score_summary: "4-1")
    @winter.matches.create!(match_date: Time.zone.local(2026, 12, 17, 19), opponent: "Tennis Addiction")
    post session_path, params: { email: @tara.email, password: "tennis-123" }
  end

  test "the Spring team page opens on Winter, with a switch back to Spring" do
    get team_path(@spring)
    assert_redirected_to team_path(@winter)
    follow_redirect!
    assert_select ".cr-season-switch .is-current", text: "Winter 2026-27"
    assert_select ".cr-season-switch a[href=?]", team_path(@spring, season: @spring.id), text: "Spring 2026"
  end

  test "the Spring season stays reachable, unchanged" do
    get team_path(@spring, season: @spring.id)
    assert_response :success
    assert_select "h1.cr-team-hero-name", text: "Kiss My Ace"
    assert_select ".cr-season-switch .is-current", text: "Spring 2026"
    assert_select ".cr-season-switch a[href=?]", team_path(@winter), text: "Winter 2026-27"
    assert_equal 1, @spring.matches.count
  end

  test "the Schedule page opens on Winter's fixtures too" do
    get team_matches_path(@spring)
    assert_redirected_to team_matches_path(@winter)
    follow_redirect!
    assert_match "Tennis Addiction", response.body
    assert_no_match "Kinetix Deuces Wild", response.body

    get team_matches_path(@spring, season: @spring.id)
    assert_response :success
    assert_match "Kinetix Deuces Wild", response.body
  end

  test "no redirect when the person isn't on the newer season" do
    other = User.create!(name: "Spring Only", email: "season-spring@example.com", password: "tennis-123")
    TeamMembership.create!(user: other, tennis_team: @spring, role: "player")
    delete session_path
    post session_path, params: { email: other.email, password: "tennis-123" }
    get team_path(@spring)
    assert_response :success
    assert_select ".cr-season-switch", count: 0
  end

  test "a team with one season has no switch and no redirect" do
    solo = TennisTeam.create!(user: @tara, name: "Pour Decisions", league_category: "USTA", league_name: "USTA")
    TeamMembership.create!(user: @tara, tennis_team: solo, role: "player")
    get team_path(solo)
    assert_response :success
    assert_select ".cr-season-switch", count: 0
  end
end
