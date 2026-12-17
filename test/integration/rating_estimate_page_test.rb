require "test_helper"

class RatingEstimatePageTest < ActionDispatch::IntegrationTest
  setup do
    @admin = User.create!(name: "Est Admin", email: "est-admin@example.com", password: "tennis-123", admin: true, ntrp_rating: 4.0)
    User.create!(name: "Est Opp", email: "est-opp@example.com", ntrp_rating: 4.0)
    %w[2026-09-09 2026-09-16 2026-09-23].each_with_index do |d, i|
      UstaLine.create!(usta_match_id: "M#{i}", match_type: "#1 Singles", line_type: "singles", match_date: Date.parse(d),
                       level: "4.0", league: "Adult 18 & Over", winner_1: "Est Admin", loser_1: "Est Opp", score: "6-3,6-4")
    end
    post session_path, params: { email: @admin.email, password: "tennis-123" }
  end

  test "admins see the estimate, its caveat and each match's rating" do
    get ratings_player_path(name: "Est Admin")
    assert_response :success
    assert_select ".cr-rp-est-tile .cr-rp-tile-label", text: "Court Report estimate"
    assert_select ".cr-rp-est-tile .cr-rp-tile-val", text: /\A\s*3\.\d\d/
    assert_select ".cr-rp-est-tile .cr-rp-tile-cap", text: /not official/
    assert_select ".cr-rp-est-note", text: /not an official USTA or NTRP rating/
    assert_select "th", text: "Match rating"
    assert_select "td.cr-rp-est-match", 3

    get ratings_path
    assert_select ".cr-rp-panel-players th", text: "Estimate"
  end

  test "with fewer than 3 matches it says so instead of a number" do
    UstaLine.where(usta_match_id: %w[M1 M2]).delete_all
    get ratings_player_path(name: "Est Admin")
    assert_select ".cr-rp-est-tile .cr-rp-tile-val", text: "Not enough yet"
    assert_select ".cr-rp-est-tile .cr-rp-tile-cap", text: /has 1/
  end

  test "a player sees her own estimate on her own page, nobody else's" do
    delete session_path
    opp = User.find_by!(name: "Est Opp")
    opp.update!(email: "est-opp2@example.com", password: "tennis-123")
    post session_path, params: { email: opp.email, password: "tennis-123" }

    get ratings_player_path(name: "Est Opp")
    assert_response :success
    assert_select ".cr-rp-est-tile .cr-rp-tile-label", text: "Court Report estimate"
    assert_select ".cr-rp-est-note", text: /Only you can see your estimate/

    get ratings_player_path(name: "Est Admin")
    assert_response :success
    assert_select ".cr-rp-est-tile", 0
    assert_select "th", text: "Match rating", count: 0

    get ratings_path
    assert_response :success
    assert_select "th", text: "Estimate", count: 0
  end
end
