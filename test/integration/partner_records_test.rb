require "test_helper"

# Tara, Dec 13 2026: "your record with each partner". One list per league,
# never blended; W–L, games won–lost, last played together; no ranking.
class PartnerRecordsTest < ActionDispatch::IntegrationTest
  setup do
    @tara = User.create!(name: "Pr Tara", email: "pr-tara@example.com", password: "tennis-123")
    @jo = User.create!(name: "JoAnne Pr", email: "pr-jo@example.com")
    @amy = User.create!(name: "Amy Pr", email: "pr-amy@example.com")
    @mate = User.create!(name: "Pr Mate", email: "pr-mate@example.com", password: "tennis-123")

    @usta = TennisTeam.create!(user: @tara, name: "Pr Aces", league_category: "USTA")
    @deltri = TennisTeam.create!(user: @tara, name: "Pr Legacy", league_category: "Local", league_name: "Del-Tri")
    [ @usta, @deltri ].each do |t|
      TeamMembership.create!(user: @tara, tennis_team: t, role: "player")
      TeamMembership.create!(user: @mate, tennis_team: t, role: "player")
    end
  end

  def line(team, date, result, partner, sets, position: 1, line_type: "doubles")
    match = team.matches.create!(opponent: "Opp #{date}", match_date: Date.parse(date))
    l = match.match_lines.create!(line_type: line_type, position: position, result: result,
                                  set1_score: sets[0], set2_score: sets[1], set3_score: sets[2])
    ([ @tara ] + Array(partner)).each { |u| l.match_line_players.create!(user: u) }
    l
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "keeps each league separate and adds up wins, losses, games and last played" do
    line(@usta, "2026-10-01", "win", @jo, [ "6-3", "6-4" ])
    line(@usta, "2026-10-08", "loss", @jo, [ "4-6", "6-3", "0-1" ])
    line(@usta, "2026-10-15", "win", @amy, [ "6-0", "6-1" ])
    line(@deltri, "2026-11-20", "win", @jo, [ "6-5", "3-4" ])
    line(@deltri, "2026-11-27", "win", nil, [ "6-2" ], line_type: "singles")

    leagues = PartnerRecords.new(PlayerRecord.new(@tara)).leagues
    assert_equal %w[USTA Del-Tri], leagues.map { |l| l[:league] }

    usta = leagues.first[:partners]
    # Most recent partner first (Amy Oct 15), not best record first.
    assert_equal [ "Amy Pr", "JoAnne Pr" ], usta.map(&:name)
    jo = usta.last
    assert_equal [ 1, 1 ], [ jo.won, jo.lost ]
    assert_equal [ 22, 17 ], [ jo.games_won, jo.games_lost ]
    assert_equal Date.new(2026, 10, 8), jo.last_played
    assert_equal @jo.id, jo.user_id

    deltri = leagues.last[:partners]
    assert_equal 1, deltri.size # singles never counts as a partner
    assert_equal [ 1, 0, 9, 9 ], [ deltri[0].won, deltri[0].lost, deltri[0].games_won, deltri[0].games_lost ]
  end

  test "league-site rows count in their own league, with USTA scores read from the player's side" do
    @tara.player_matches.create!(source: "usta", source_key: "9-#1 Doubles", league: "USTA", division: "18+",
                                 played_on: Date.new(2026, 6, 1), match_label: "USTA League", line_label: "#1 Doubles",
                                 partner: "Joanne Pr", score: "6-2, 6-4", result: "loss")
    @tara.player_matches.create!(source: "bux", source_key: "b1", league: "Bux-Mont", played_on: Date.new(2026, 5, 1),
                                 match_label: "Advantage Us vs Smashers", line_label: "2", partner: "Kim Nobody",
                                 score: "6-4 3-3", result: "win")

    leagues = PartnerRecords.new(PlayerRecord.new(@tara)).leagues
    usta = leagues.find { |l| l[:league] == "USTA" }[:partners].first
    assert_equal "JoAnne Pr", usta.name # the Court Report spelling
    assert_equal @jo.id, usta.user_id
    assert_equal [ 6, 12 ], [ usta.games_won, usta.games_lost ]

    bux = leagues.find { |l| l[:league] == "Bux-Mont" }[:partners].first
    assert_equal [ 9, 7 ], [ bux.games_won, bux.games_lost ]
    assert_nil bux.user_id
  end

  test "the profile shows one card per league and no best-partner ranking list" do
    line(@usta, "2026-10-01", "win", @jo, [ "6-3", "6-4" ])
    line(@deltri, "2026-11-20", "loss", @amy, [ "3-6" ])
    @tara.player_matches.create!(source: "deltri", source_key: "d1", league: "Del-Tri", played_on: Date.new(2026, 3, 1),
                                 match_label: "Other vs Club", line_label: "1", partner: "Amy Pr", result: "win")

    sign_in(@tara)
    get profile_path
    assert_response :success
    assert_select "#partners .cr-section-title", text: "Your record with each partner"
    assert_select "#partners .cr-pr-league", 2
    assert_select "#partners .cr-pr-league", text: /USTA/
    assert_select "#partners .cr-pr-league", text: /Del-Tri/
    assert_select "#partners .cr-pr-row:not(.cr-pr-head) .cr-pr-rec", text: "1–0"
    assert_select "#partners .cr-pr-name a[href=?]", player_path(@jo), text: "JoAnne Pr"
    assert_select "#partners .cr-pr-note", text: /only the lines that have set scores/
    assert_no_match(/Doubles Partner Win %/, response.body)

    # A teammate sees the same facts on Tara's page.
    sign_in(@mate)
    get player_path(@tara)
    assert_select "#partners .cr-section-title", text: "Pr's record with each partner"
    assert_select "#partners .cr-pr-league", 2
  end

  test "the Stats for one team view shows only that team's partners" do
    line(@usta, "2026-10-01", "win", @jo, [ "6-3", "6-4" ])
    line(@deltri, "2026-11-20", "loss", @amy, [ "3-6" ])
    sign_in(@tara)
    get player_path(@tara, team: @deltri.id)
    assert_select "#partners .cr-pr-league", 1
    assert_select "#partners .cr-pr-league", text: /Del-Tri/
  end
end
