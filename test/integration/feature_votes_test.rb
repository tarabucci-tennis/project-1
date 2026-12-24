require "test_helper"

# Private thumbs up or down on features (Tara, Dec 24 2026).
class FeatureVotesTest < ActionDispatch::IntegrationTest
  FRAME = { "Turbo-Frame" => "cr-feature-vote" }.freeze

  setup do
    @me = User.create!(name: "Vote Player", email: "vote-player@example.com", password: "tennis-123")
    @other = User.create!(name: "Other Player", email: "vote-other@example.com", password: "tennis-123")
    @admin = User.create!(name: "Vote Admin", email: "vote-admin@example.com", password: "tennis-123", admin: true)
  end

  def sign_in(u) = post(session_path, params: { email: u.email, password: "tennis-123" })
  def vote(value, feature = "my_teams") = post(feature_votes_path, params: { feature: feature, vote: value }, headers: FRAME)

  test "a player votes, changes her mind, and takes it back" do
    sign_in(@me)
    get teams_path
    assert_select "#cr-feature-vote .cr-fv-q", text: "Do you like the My Teams page?"
    assert_select ".cr-fv-btn.is-on", count: 0

    vote("up")
    assert_response :success
    assert_select "turbo-frame#cr-feature-vote .cr-fv-btn[aria-label='Thumbs up'][aria-pressed=true]"
    assert_select "nav", count: 0
    assert_equal [ true ], @me.feature_votes.pluck(:liked)

    vote("down")
    assert_equal [ false ], @me.feature_votes.pluck(:liked)
    assert_select ".cr-fv-why[popovertarget=cr-beta-pop]", text: "Tell us what to fix"

    vote("down")
    assert_empty @me.feature_votes.reload
  end

  test "votes stay private: other players see no votes, only admins see who voted" do
    sign_in(@me)
    vote("up")

    sign_in(@other)
    get teams_path
    assert_select ".cr-fv-btn.is-on", count: 0
    assert_no_match(/Vote Player/, response.body)
    get admin_feedback_path
    assert_redirected_to root_path

    sign_in(@admin)
    get admin_feedback_path
    assert_select ".cr-fv-row", FeatureVote::FEATURES.size
    assert_select ".cr-fv-row:first-child .cr-fv-cell", text: /Up 1\s*Vote Player/
    assert_select ".cr-fv-row:first-child .cr-fv-cell", text: "Down 0"
  end

  test "signed-out visitors can't vote, and made-up votes are refused" do
    vote("up")
    assert_redirected_to login_path
    sign_in(@me)
    vote("up", "nonsense")
    assert_response :unprocessable_entity
    vote("sideways")
    assert_response :unprocessable_entity
    assert_equal 0, FeatureVote.count
  end

  test "pages that aren't features don't ask, and signed-out visitors aren't asked" do
    get about_path
    assert_select "#cr-feature-vote", count: 0
    sign_in(@me)
    get settings_path
    assert_select "#cr-feature-vote", count: 0
    get profile_path
    assert_select "#cr-feature-vote .cr-fv-q", text: "Do you like the player profile?"
  end

  test "every page in the list is a real page" do
    FeatureVote::FEATURES.each_value do |feature|
      feature.pages.each do |page|
        controller, action = page.split("#")
        assert_includes "#{controller}_controller".camelize.constantize.action_methods, action, page
      end
    end
  end

  test "merging two records of one person keeps one vote; removing a player removes hers" do
    twin = User.create!(name: "Vote Playerr")
    FeatureVote.create!(user: @me, feature: "my_teams", liked: true)
    FeatureVote.create!(user: twin, feature: "my_teams", liked: false)
    FeatureVote.create!(user: twin, feature: "profile", liked: true)
    UserMerge.new(@me, twin, name: @me.name).call
    assert_equal({ "my_teams" => true, "profile" => true }, @me.feature_votes.reload.to_h { |v| [ v.feature, v.liked ] })
    @me.destroy!
    assert_equal 0, FeatureVote.count
  end
end
