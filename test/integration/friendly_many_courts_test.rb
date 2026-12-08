require "test_helper"

# Any number of courts (Tara, Dec 7 2026): coaches, teams and clubs can run a
# friendly or round robin as big as they like. Every 4 names = 1 more court.
class FriendlyManyCourtsTest < ActionDispatch::IntegrationTest
  setup do
    @org = User.create!(name: "Big Host", email: "big-host@example.com", password: "tennis-123")
    @fr = @org.organized_friendlies.create!(kind: "round_robin", starts_at: 1.hour.ago, ends_at: 1.hour.from_now)
    120.times { |i| @fr.spots.create!(name: "Player #{i + 1}") }
  end

  test "120 players make 30 courts, a full lineup and scores on court 30" do
    assert_equal 30, @fr.reload.courts_needed
    assert_empty @fr.waitlist

    sign_in_as(@org)
    post friendly_lineup_path(@fr)
    @fr.reload
    assert_equal 30, @fr.lineup_sets.first["courts"].size
    assert_equal 120, @fr.lineup_sets.first["courts"].flatten.uniq.size

    post friendly_scores_path(@fr), params: { score: { court: 30, pair_a: "A & B", pair_b: "C & D", entered_by: "Coach",
                                                       set1_a: "6", set1_b: "3" } }
    assert @fr.scores.exists?(court: 30)
    get friendly_path(@fr)
    assert_response :success
    assert_select "option[value='30']"
  end

  def sign_in_as(u) = post(session_path, params: { email: u.email, password: "tennis-123" })
end
