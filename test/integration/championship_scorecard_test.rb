require "test_helper"

# Districts files from TennisLink's Championship Reports (Tara, Dec 13 2026:
# her AGC Aces Districts upload was turned away). Same layout as the real
# files, made-up names.
class ChampionshipScorecardTest < ActionDispatch::IntegrationTest
  def self.line_row(ctl, label, home, visitor, winner, score)
    h = home.each_with_index.map { |n, i| %(<a id="ctl00_mainContent_gvScore_#{ctl}_lnkHomePlayer#{i + 1}" href="x">#{n}</a><br />) }.join
    v = visitor.each_with_index.map { |n, i| %(<a id="ctl00_mainContent_gvScore_#{ctl}_lnkVPlayer#{i + 1}" href="x">#{n}</a><br />) }.join
    # TennisLink names the check image imgVisitorPlayer whichever side won.
    mark = %(<img id="imgVisitorPlayer" src="/images/mark.gif" alt="" />)
    <<~ROW
      <tr><td><span id="ctl00_mainContent_gvScore_#{ctl}_lblMatch">#{label}</span></td>
      <td>#{h}<span id="ctl00_mainContent_gvScore_#{ctl}_lblStatus">Completed</span></td>
      <td>#{winner == :home ? mark : ""}</td>
      <td><span id="ctl00_mainContent_gvScore_#{ctl}_lblVs">Vs.</span></td>
      <td>#{v}</td><td>#{winner == :visitor ? mark : ""}</td><td>#{score}</td></tr>
    ROW
  end

  SCORECARD = <<~HTML.freeze
    <table><tr><td>Championship</td><td>Level</td></tr>
    <tr><td>4.5/4.0/3.5 Women Tri-Level</td><td>USTA/MIDDLE STATES - PHILADELPHIA</td></tr></table>
    <table><tr><td><span id="ctl00_mainContent_lblMsg">Match #3100001 for USTA/MIDDLE STATES - PHILADELPHIA - 4.5/4.0/3.5 Women Tri-Level</span></td></tr>
    <tr><td><span id="ctl00_mainContent_lblMatchPlayed">Date Match Played:12/5/2026</span></td>
    <td><span id="ctl00_mainContent_lblScheduled">Date Scheduled:12/5/2026</span></td></tr></table>
    <table><tr><td>Match</td>
    <td><a id="ctl00_mainContent_lnkHomeTeam"><span id="ctl00_mainContent_lblHomeName">Home Team: Test Aces</span></a> Team ID:3509000001</td>
    <td></td><td>Vs.</td>
    <td><a id="ctl00_mainContent_lnkVisitingTeam"><span id="ctl00_mainContent_lblVisitTeam">Visiting Team: Rival Slice</span></a> Team ID:*****</td>
    <td></td><td>3rd Set Tie-break</td></tr>
    #{line_row("ctl01", "4.5 1 Doubles", [ "Ann Ours", "Bea Ours" ], [ "Rita Rival", "Rhea Rival" ], :home, "6-4<br />6-4")}
    #{line_row("ctl02", "4.0 2 Doubles", [ "Cat Ours", "Dee Ours" ], [ "Rose Rival", "Ruby Rival" ], :home, "6-3<br />2-6<br />1-0")}
    #{line_row("ctl03", "3.5 3 Doubles", [ "Eve Ours", "Fay Ours" ], [ "Rae Rival", "Roz Rival" ], :visitor, "4-6<br />7-5<br />1-0")}
    </table>
  HTML

  STANDINGS = <<~HTML.freeze
    <table><tr><td>Team Standings By Championship Report&nbsp; As of Today's Date: 12/13/2026</td></tr>
    <tr><td>Test Aces</td><td>2</td><td>1</td></tr></table>
  HTML

  setup do
    @owner = User.create!(name: "Champ Owner", email: "champ-owner@example.com", password: "tennis-123")
    @player = User.create!(name: "Ann Ours", email: "champ-player@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @owner, name: "Test Aces", league_category: "USTA", league_name: "USTA Adult Tri-Level",
                               flight: "Tri Level Womens 4.5-3.5 Wednesday")
    TeamMembership.create!(user: @player, tennis_team: @team, role: "player")
    post session_path, params: { email: @player.email, password: "tennis-123" }
  end

  def upload(*htmls)
    files = htmls.map do |html|
      f = Tempfile.new([ "champ", ".xls" ])
      f.write(html)
      f.rewind
      Rack::Test::UploadedFile.new(f.path, "application/vnd.ms-excel")
    end
    post usta_upload_team_path(@team), params: { files: files }
  end

  test "reads a championship scorecard: teams, lines, winner by side of Vs., Districts" do
    card = UstaScorecardParser.parse(SCORECARD)
    assert card.scorecard?
    assert_equal [ "3100001", "Test Aces", "Rival Slice", Date.new(2026, 12, 5) ],
                 [ card.match_id, card.home_team, card.visitor_team, card.date ]
    assert_equal "Districts", card.playoff_level
    assert_equal [ "4.5 Doubles", "4.0 Doubles", "3.5 Doubles" ], card.lines.map(&:label)
    assert_equal [ 1, 2, 3 ], card.lines.map(&:number)
    assert_equal %i[home home visitor], card.lines.map(&:winner)
    assert_equal [ "Rita Rival", "Rhea Rival" ], card.lines.first.visitor_players
    assert_equal %w[4-6 7-5 1-0], card.lines.last.sets
  end

  test "uploading it shows the preview, and saving makes the Districts match with every line from our side" do
    upload(SCORECARD)
    assert_response :success
    assert_match "Check before saving", response.body

    assert UstaScorecardImport.new(@team, UstaScorecardParser.parse(SCORECARD)).apply!
    match = @team.matches.find_by!(opponent: "Rival Slice")
    assert_equal "Districts", match.playoff_level
    assert_equal [ "win", "2-1" ], [ match.result, match.score_summary ]
    lines = match.match_lines.order(:position).to_a
    assert_equal %w[win win loss], lines.map(&:result)
    assert_equal [ "6-4", "5-7", "0-1" ], [ lines[2].set1_score, lines[2].set2_score, lines[2].set3_score ]
  end

  test "the Districts Team Standings file says what to upload instead" do
    upload(STANDINGS)
    assert_redirected_to usta_upload_team_path(@team)
    assert_equal UstaUploadsController::CHAMPIONSHIP_STANDINGS, flash[:alert]
  end

  test "a Districts scorecard moves a match already on the schedule into Districts" do
    existing = @team.matches.create!(match_date: Time.zone.local(2026, 12, 5, 12), opponent: "Rival Slice",
                                     result: "win", score_summary: "2-1")
    assert UstaScorecardImport.new(@team, UstaScorecardParser.parse(SCORECARD)).apply!
    assert_equal "Districts", existing.reload.playoff_level
    assert_equal 3, existing.match_lines.count
  end

  test "the Districts tab shows the full scorecard with each player's rating under the name" do
    @player.update!(ntrp_rating: 4.5)
    User.create!(name: "Rita Rival", email: "rita-rival@example.com", ntrp_rating: 4.0)
    assert UstaScorecardImport.new(@team, UstaScorecardParser.parse(SCORECARD)).apply!
    get team_path(@team)
    assert_response :success
    sheet = css_select(".cr-sheet").first
    assert sheet, "the Districts match shows the scorecard"
    assert_match "Rita Rival", sheet.text
    ratings = css_select(".cr-sheet-player").map { |el| el.text.squish }
    assert_includes ratings, "Ann Ours 4.5"
    assert_includes ratings, "Rita Rival 4.0"
    assert_includes ratings, "Rhea Rival —"
  end
end
