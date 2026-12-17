require "test_helper"

# The "Can you play?" link: captains text it, players tap Yes / No by their
# name without an account, and the answer is their availability.
class MatchPollTest < ActionDispatch::IntegrationTest
  setup do
    @captain = User.create!(name: "Poll Cap", email: "poll-cap@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @captain, name: "Poll Club", league_category: "Local", league_name: "Del-Tri")
    TeamMembership.create!(user: @captain, tennis_team: @team, role: "captain")
    @ann = User.create!(name: "Ann Player", email: "ann-poll@example.com")
    TeamMembership.create!(user: @ann, tennis_team: @team, role: "player")
    @match = @team.matches.create!(match_date: 4.days.from_now, opponent: "Rival Club")
  end

  test "the captain's button carries the text and a private link" do
    post session_path, params: { email: @captain.email, password: "tennis-123" }
    get team_match_path(@team, @match)
    button = css_select("button.cr-share-btn").find { |b| b.text.include?("Ask who can play") }
    assert button, "Ask who can play button"
    assert_includes button["data-share-text"], "Can you play? Tap your name, then Yes or No"
    token = @match.reload.availability_token
    assert token.present?
    assert_equal match_poll_url(token), button["data-share-url"]
  end

  test "a player answers without an account and it saves as availability" do
    token = @match.availability_token!
    get match_poll_path(token)
    assert_response :success
    assert_select ".cr-poll-name", text: /Ann Player/

    post match_poll_answer_path(token), params: { user_id: @ann.id, status: "in" }
    assert_redirected_to match_poll_path(token, anchor: "p#{@ann.id}")
    assert_equal "in", @match.availability_for(@ann).status

    post match_poll_answer_path(token), params: { user_id: @ann.id, status: "out" }
    assert_equal "out", @match.availability_for(@ann).reload.status

    get match_poll_path(token)
    assert_select ".cr-poll-row-me .cr-poll-you", text: "You"
    assert_select ".cr-poll-row-me .cr-poll-btn-no.is-on"
  end

  test "only people on the team can be answered for, and bad links are refused" do
    stranger = User.create!(name: "Not Here", email: "not-here-poll@example.com")
    token = @match.availability_token!
    post match_poll_answer_path(token), params: { user_id: stranger.id, status: "in" }
    assert_nil @match.availability_for(stranger)

    get match_poll_path("nope")
    assert_response :not_found
  end

  test "the captain sees who said yes on the Set Lineup page" do
    Availability.create!(user: @ann, match: @match, status: "in")
    post session_path, params: { email: @captain.email, password: "tennis-123" }
    get edit_team_match_lineup_path(@team, @match)
    assert_select ".cr-lineup-said", text: /Can play: Ann Player/
  end

  # ── Subs: "Can you sub?" (Tara, Dec 13 2026) ──

  test "a saved sub answers the subs link and the captain sees it" do
    sub = User.create!(name: "Sally Sub", email: "sally-sub@example.com")
    @team.team_subs.create!(user: sub, added_by: @captain)
    token = @match.availability_token!

    get match_sub_poll_path(token)
    assert_response :success
    assert_select ".cr-poll-ask", text: /Can you sub\?/
    assert_select ".cr-poll-name", text: /Sally Sub/
    assert_select ".cr-poll-name", text: /Ann Player/, count: 0

    post match_poll_answer_path(token), params: { user_id: sub.id, status: "in", subs: "1" }
    assert_redirected_to "#{match_sub_poll_path(token)}#p#{sub.id}"
    assert_equal "in", @match.availability_for(sub).status

    counts = @match.availability_counts
    assert_equal 0, counts[:in], "subs aren't counted as teammates"
    assert_equal 1, counts[:sub_in]

    post session_path, params: { email: @captain.email, password: "tennis-123" }
    get edit_team_match_lineup_path(@team, @match)
    assert_select ".cr-lineup-said", text: /Sally Sub \(sub\)/
    assert_select ".cr-lp-chip-sub", text: /Sally Sub/
  end

  test "someone not on the subs list can't answer the subs link" do
    stranger = User.create!(name: "Not A Sub", email: "not-a-sub@example.com")
    token = @match.availability_token!
    post match_poll_answer_path(token), params: { user_id: stranger.id, status: "in", subs: "1" }
    assert_nil @match.availability_for(stranger)
  end

  test "Set Lineup says how many players are still needed and offers Ask subs" do
    sub = User.create!(name: "Sally Sub", email: "sally-sub2@example.com")
    @team.team_subs.create!(user: sub, added_by: @captain)
    Availability.create!(user: @ann, match: @match, status: "in")
    post session_path, params: { email: @captain.email, password: "tennis-123" }
    get edit_team_match_lineup_path(@team, @match)
    needed = @match.players_needed
    assert_select ".cr-lineup-short", text: /You need #{needed - 1} more player/
    button = css_select(".cr-lineup-short button.cr-share-btn").first
    assert button, "Ask subs button"
    assert_includes button["data-share-text"], "Can you sub?"
    assert_equal match_sub_poll_url(@match.reload.availability_token), button["data-share-url"]
  end

  test "no Ask subs button when the team has no subs" do
    post session_path, params: { email: @captain.email, password: "tennis-123" }
    get team_match_path(@team, @match)
    assert css_select("button.cr-share-btn").none? { |b| b.text.include?("Ask subs") }
    get edit_team_match_lineup_path(@team, @match)
    assert_select ".cr-lineup-short a", text: /Add subs on the Subs tab/
  end
end
