require "test_helper"

# Screenshot reader (Tara, Dec 8 2026): Claude reads a scorecard picture and
# fills her score form. Paid, so every cap is tested. No real API calls.
class ScreenshotReaderTest < ActionDispatch::IntegrationTest
  FakeUsage = Struct.new(:input_tokens, :output_tokens)
  FakeBlock = Struct.new(:type, :text)
  FakeResponse = Struct.new(:content, :usage)

  class FakeClient
    attr_reader :calls, :last_params
    def initialize(json) = (@json = json; @calls = 0)
    def messages = self
    def create(**params)
      @last_params = params
      @calls += 1
      FakeResponse.new([ FakeBlock.new(:text, @json) ], FakeUsage.new(2000, 300))
    end
  end

  READ = {
    note: "",
    lines: [
      { line_type: "singles", line_number: 1, line_label: "Singles 1", our_players: [ "Cat Shot" ], their_players: [ "Opp One" ],
        sets: [ { ours: 6, theirs: 1 }, { ours: 6, theirs: 2 } ], our_result: "win" },
      { line_type: "doubles", line_number: 2, line_label: "Doubles 2", our_players: [ "Amy Shot", "Bea Shot" ],
        their_players: [ "Opp Two", "Opp Three" ], sets: [ { ours: 4, theirs: 6 }, { ours: 6, theirs: 3 }, { ours: 10, theirs: 7 } ],
        our_result: "win" }
    ]
  }.to_json

  setup do
    @cap = User.create!(name: "Shot Cap", email: "shot-cap@example.com", password: "tennis-123")
    @amy = User.create!(name: "Amy Shot", email: "amy-shot@example.com", password: "tennis-123")
    @bea = User.create!(name: "Bea Shot", email: "bea-shot@example.com", password: "tennis-123")
    @cat = User.create!(name: "Cat Shot", email: "cat-shot@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @cap, name: "Shot Aces", league_category: "USTA",
                               league_name: "USTA Adult 18 & Over", line_format: "1S3D")
    TeamMembership.create!(user: @cap, tennis_team: @team, role: "captain")
    [ @amy, @bea, @cat ].each { |u| TeamMembership.create!(user: u, tennis_team: @team, role: "player") }
    @match = @team.matches.create!(opponent: "Ball Busters", match_date: 1.day.ago)
    @fake = FakeClient.new(READ)
    ScoreReader.client_override = @fake
    @old_key = ENV["ANTHROPIC_API_KEY"]
    ENV["ANTHROPIC_API_KEY"] = "test-key"
  end

  teardown do
    ScoreReader.client_override = nil
    ENV["ANTHROPIC_API_KEY"] = @old_key
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  def picture(type = "image/png")
    Rack::Test::UploadedFile.new(StringIO.new("fake-png-bytes"), type, original_filename: "card.png")
  end

  test "her line, sets, partner and opponents come back filled in; nothing saves yet" do
    sign_in(@amy)
    get my_line_team_match_path(@team, @match)
    assert_select "form.cr-sr-box[action=?]", read_score_team_match_path(@team, @match)

    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_response :success
    assert_equal 1, @fake.calls
    assert_select "input[name='line[position]'][value='3'][checked]"
    assert_select "input[name='line[set3_ours]'][value='10']"
    assert_select "input[name='line[set1_theirs]'][value='6']"
    assert_select "select#my_line_partner option[selected]", text: /Bea Shot/
    assert_select "input#my_line_opponents[value=?]", "Opp Two / Opp Three"
    assert_select ".cr-sr-read li", 2
    assert @match.match_lines.none?(&:scored?), "a read never saves by itself"
    assert_equal 1, ScoreRead.count
  end

  test "a teammate reuses the match's read for free" do
    sign_in(@amy)
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    sign_in(@cat)
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 1, @fake.calls
    assert_equal 1, ScoreRead.count
    assert_select "input[name='line[position]'][value='1'][checked]"
  end

  test "daily cap per player" do
    ScoreRead::PER_USER_PER_DAY.times do |i|
      m = @team.matches.create!(opponent: "Other #{i}", match_date: 2.days.ago)
      ScoreRead.create!(user: @amy, match: m, status: "empty", model: "claude-opus-5-5")
    end
    sign_in(@amy)
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 0, @fake.calls
    assert_match "screenshots today", flash[:alert]
  end

  test "monthly cap switches the reader off" do
    ENV["SCORE_READER_MONTHLY_LIMIT"] = "1"
    m = @team.matches.create!(opponent: "Other", match_date: 2.days.ago)
    ScoreRead.create!(user: @bea, match: m, status: "ok", model: "claude-opus-5-5", result_json: READ)
    sign_in(@amy)
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 0, @fake.calls
    assert_match "paused for this month", flash[:alert]
  ensure
    ENV.delete("SCORE_READER_MONTHLY_LIMIT")
  end

  test "no key on the server: no box, no call" do
    ENV["ANTHROPIC_API_KEY"] = nil
    sign_in(@amy)
    get my_line_team_match_path(@team, @match)
    assert_select "form.cr-sr-box", 0
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 0, @fake.calls
  end

  test "not once the team result and line scores are in, and only pictures" do
    sign_in(@amy)
    post read_score_team_match_path(@team, @match), params: { screenshot: picture("application/pdf") }
    assert_equal 0, @fake.calls
    @match.update!(result: "win")
    line = @match.match_lines.find_or_create_by!(position: 1) { |l| l.line_type = "doubles" }
    line.update!(result: "won", set1_score: "6-0", set2_score: "6-0")
    post read_score_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 0, @fake.calls
  end

  test "admin sees this month's count" do
    ScoreRead.create!(user: @amy, match: @match, status: "ok", model: "claude-opus-5-5", input_tokens: 2000, output_tokens: 300)
    @cap.update!(admin: true)
    sign_in(@cap)
    get admin_score_reads_path
    assert_response :success
    assert_select ".cr-mem-stat strong", text: "1 / 300"
  end

  test "captain's Enter scores: one picture fills every line, nothing saves yet" do
    sign_in(@cap)
    get edit_results_team_match_path(@team, @match)
    assert_select "form.cr-sr-box[action='#{read_scores_team_match_path(@team, @match)}']"

    post read_scores_team_match_path(@team, @match), params: { screenshot: picture }
    assert_response :success
    assert_match "2 lines filled in", flash[:notice]
    singles = @match.match_lines.find_by(position: 1)
    dbl2 = @match.match_lines.find_by(position: 3)
    assert_select "input[name='lines[#{singles.id}][set1_ours]'][value='6']"
    assert_select "input[name='lines[#{dbl2.id}][set3_ours]'][value='10']"
    assert_select "input[name='lines[#{dbl2.id}][opponents]'][value='Opp Two / Opp Three']"
    assert_select "select[name='lines[#{dbl2.id}][player_ids][]'] option[selected][value='#{@amy.id}']"
    assert_select "input#line_#{singles.id}_win[checked]"
    assert_nil singles.reload.set1_score
    assert_nil @match.reload.result
    assert_equal 1, @fake.calls
  end

  test "players can't use the captain's whole-match reader" do
    sign_in(@amy)
    post read_scores_team_match_path(@team, @match), params: { screenshot: picture }
    assert_equal 0, @fake.calls
  end

  test "the reader is told our players' names so a names-only scorecard can be read" do
    sign_in @cap
    post read_scores_team_match_path(@team, @match), params: { screenshot: picture }
    text = @fake.last_params[:messages].first[:content].find { |c| c[:type] == "text" }[:text]
    [ "Amy Shot", "Bea Shot", "Cat Shot" ].each { |n| assert_includes text, n }
    assert_includes text, "PLAYER NAMES first"
  end
end
