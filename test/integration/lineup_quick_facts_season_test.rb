require "test_helper"

# Lineup Quick Facts follow this season (current teams) and give the usual
# line per league (Tara, Dec 13 2026).
class LineupQuickFactsSeasonTest < ActionDispatch::IntegrationTest
  setup do
    @me = User.create!(name: "Quick Facts Me", email: "qf-me@example.com", password: "tennis-123")
    @heather = User.create!(name: "Heather Partner")
    @other = User.create!(name: "Other Partner")

    @deltri = team("Legacy 1", league_category: "Local", league_name: "Del-Tri", start_date: Date.new(2026, 10, 1))
    @usta = team("KMA Winter", league_category: "USTA", start_date: Date.new(2026, 11, 1))
    @old = team("Legacy 2", league_category: "Local", league_name: "Del-Tri", start_date: Date.new(2025, 10, 1))
    @old.update!(archived: true)

    # This season: Del-Tri 6D x3 with Heather + 5D x1, USTA 1S x2.
    3.times { |i| line(@deltri, Date.new(2026, 10, 10 + i), 6, partner: @heather) }
    line(@deltri, Date.new(2026, 10, 20), 5, partner: @heather)
    2.times { |i| line(@usta, Date.new(2026, 11, 10 + i), 1, singles: true) }
    # Last season: lots of 3D. Must not count.
    6.times { |i| line(@old, Date.new(2025, 11, 1 + i), 3, partner: @other) }

    post session_path, params: { email: @me.email, password: "tennis-123" }
  end

  test "quick facts: this season, one row per league, best partner per league" do
    get profile_path
    assert_response :success
    facts = css_select(".cr-lineup-facts").first.text.squish
    assert_includes facts, "This season"
    rows = css_select(".cr-qf-row:not(.cr-qf-head)").map { |r| r.text.squish }
    assert_equal 2, rows.size
    deltri = rows.find { |r| r.start_with?("Del-Tri") }
    usta = rows.find { |r| r.start_with?("USTA") }
    assert_includes deltri, "Legacy 1"
    assert_includes deltri, "6D 3 of 4"
    assert_includes deltri, "Heather Partner"
    assert_includes usta, "KMA Winter"
    assert_includes usta, "1S 2 of 2"
    assert_includes usta, "2 matches"
    assert_not_includes facts, "3D"
    assert_not_includes facts, "Legacy 2"
    assert_not_includes facts, "Other Partner"
    assert_includes facts, "6 matches"

    # Whole career still counted in Playing Stats below.
    assert_includes response.body, "12 matches"
  end

  test "Stats for one league shows only that league" do
    get player_path(@me, league: "Del-Tri")
    assert_response :success
    assert_select "option[selected]", text: "Del-Tri"
    rows = css_select(".cr-qf-row:not(.cr-qf-head)").map { |r| r.text.squish }
    assert_equal 1, rows.size
    assert rows.first.start_with?("Del-Tri")
    # Playing Stats cover every Del-Tri season (4 this season + 6 last).
    assert_includes response.body, "10 matches"
  end

  test "one team picked in Stats for shows that team" do
    get player_path(@me, team: @usta.id)
    facts = css_select(".cr-lineup-facts").first.text.squish
    assert_includes facts, "KMA Winter"
    assert_includes facts, "1S 2 of 2"
  end

  private

  def team(name, **attrs)
    t = @me.tennis_teams.create!(name: name, **attrs)
    TeamMembership.find_or_create_by!(user: @me, tennis_team: t)
    t
  end

  def line(team, date, position, partner: nil, singles: false)
    match = team.matches.create!(match_date: date.in_time_zone.change(hour: 12), opponent: "Opp", result: "win")
    l = match.match_lines.create!(line_type: singles ? "singles" : "doubles", position: position, set1_score: "6-2", result: "win")
    l.match_line_players.create!(user: @me)
    l.match_line_players.create!(user: partner) if partner
  end
end
