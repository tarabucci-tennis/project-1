require "test_helper"
require_relative "../services/usta_scorecard_import_test"

# Tara, Dec 8 2026: "my biggest problem is uploading the results of all the
# games that I play on USTA", for players and for captains.
class UstaResultsEasyTest < ActionDispatch::IntegrationTest
  def ipr_html(player, rows, champ_rows: [])
    row = lambda do |id, date, type, w1, w2, l1, l2, score, level = "4.0"|
      <<~ROW
        <tr><td><a href="#">#{id} </a></td><td>#{date}</td><td>#{type}</td>
        <td id="tdIndvWinner1Name">#{w1}</td><td id="tdIndvWinner2Name">#{w2}</td>
        <td id="tdIndvLoser1Name">#{l1}</td><td id="tdIndvLoser2Name">#{l2}</td>
        <td>#{score}</td><td>#{level} </td></tr>
      ROW
    end
    champ = champ_rows.any? ? %(<table id="rptChampionResultsForIndividual">#{champ_rows.map { |r| row.call(*r) }.join}</table>) : ""
    <<~HTML
      <table>
        <tr><td>Player Name</td></tr><tr><td>#{player}</td></tr>
        <tr><td class="bottom">USTA/MIDDLE STATES</td><td class="bottom">PHILADELPHIA</td><td colspan="3">Adult 18 &amp; Over Women 4.0</td></tr>
        #{rows.map { |r| row.call(*r) }.join}
      </table>
      #{champ}
    HTML
  end

  def file(html, name = "card.xls")
    Rack::Test::UploadedFile.new(StringIO.new(html), "application/vnd.ms-excel", original_filename: name)
  end

  setup do
    @jane = User.create!(name: "Jane Tester", email: "jane-easy@example.com", password: "tennis-123")
    @amy = User.create!(name: "Amy Partner", email: "amy-easy@example.com")
    @team = @jane.tennis_teams.create!(name: "Test Aces", league_category: "USTA", league_name: "Adult 18 & Over", line_format: "1S, 3D")
    [ @jane, @amy ].each { |u| TeamMembership.create!(user: u, tennis_team: @team, role: "player") }
    @match = @team.matches.create!(match_date: Time.zone.local(2026, 4, 14, 18), opponent: "Rivals")
    post session_path, params: { email: @jane.email, password: "tennis-123" }
  end

  test "a player's own USTA file fills her line on the team match, so her partner's team stats count it too" do
    post profile_usta_results_path, params: { file: file(ipr_html("Jane Tester", [
      [ "1012000001", "04/14/2026", "#2 Doubles", "Jane Tester", "Amy Partner", "Opp One", "Opp Two", "6-3, 6-4" ]
    ])) }
    assert_match "1 line was also added", flash[:notice]

    line = @match.reload.match_lines.find_by(position: 3) # 1S + 3D: #2 Doubles is the 3rd line
    assert_equal [ "doubles", "win", "6-3", "6-4", "Opp One / Opp Two" ],
                 [ line.line_type, line.result, line.set1_score, line.set2_score, line.opponents ]
    assert_equal [ @jane, @amy ].map(&:id).sort, line.players.map(&:id).sort

    cards = PlayerRecord.team_cards(@team, [ @amy.id ])
    assert_equal 1, cards[@amy.id][:won]
    assert_equal 1, PlayerRecord.new(@jane.reload).entries.size, "counted once on her profile"
  end

  test "a line that already has a score is never changed by a player's file" do
    line = @match.match_lines.create!(position: 3, line_type: "doubles", result: "loss", set1_score: "2-6")
    post profile_usta_results_path, params: { file: file(ipr_html("Jane Tester", [
      [ "1012000001", "04/14/2026", "#2 Doubles", "Jane Tester", "Amy Partner", "Opp One", "Opp Two", "6-3, 6-4" ]
    ])) }
    assert_equal [ "loss", "2-6" ], [ line.reload.result, line.set1_score ]
  end

  test "Districts results in the player's file are read too" do
    result = UstaResultsParser.parse(ipr_html("Jane Tester", [], champ_rows: [
      [ "1012000009", "12/05/2026", "#1 Doubles", "Jane Tester", "Amy Partner", "Opp One", "Opp Two", "6-1, 6-2" ]
    ]))
    assert_equal 1, result.match_count
    assert_equal Date.new(2026, 12, 5), result.leagues.first.matches.first.date
  end

  test "a Tri-Level line is picked by its level" do
    tri = @jane.tennis_teams.create!(name: "Tri Test", league_category: "USTA", league_name: "USTA Adult Tri-Level",
                                     flight: "Tri Level Womens 4.5-3.5 Wednesday")
    [ @jane, @amy ].each { |u| TeamMembership.create!(user: u, tennis_team: tri, role: "player") }
    m = tri.matches.create!(match_date: Time.zone.local(2026, 12, 5, 9), opponent: "Rivals", playoff_level: "Districts")
    post profile_usta_results_path, params: { file: file(ipr_html("Jane Tester", [
      [ "1012000010", "12/05/2026", "#1 Doubles", "Opp One", "Opp Two", "Jane Tester", "Amy Partner", "6-4, 6-4", "4.0" ]
    ])) }
    line = m.reload.match_lines.sole
    assert_equal [ 2, "loss", "4-6" ], [ line.position, line.result, line.set1_score ]
  end

  test "a captain picks several Scorecards at once and each is saved onto its match" do
    team = TennisTeam.create!(user: @jane, name: "Test Hards", league_category: "USTA", league_name: "USTA Adult Tri-Level")
    TeamMembership.create!(user: @jane, tennis_team: team, role: "captain")
    other = UstaScorecardImportTest::HTML.sub("Test-Hards", "Nobody Else")
    district = UstaScorecardImportTest::HTML.sub("Adult Tri-Level League", "Adult Tri-Level District Championship")
                                            .gsub("9/30/2026", "12/5/2026").sub("# 1001", "# 2002")

    post usta_upload_team_path(team), params: { files: [ file(UstaScorecardImportTest::HTML, "a.xls"), file(district, "b.xls"),
                                                         file(other, "c.xls"), file("<p>hi</p>", "d.xls") ] }
    assert_response :success
    assert_match "2 of 4 files saved", response.body
    assert_match "different team", response.body
    assert_match "not a match Scorecard", response.body

    dec5 = team.matches.detect { |m| m.match_date.to_date == Date.new(2026, 12, 5) }
    assert_equal "Districts", dec5.playoff_level
    assert_equal 2, dec5.match_lines.count

    # A second match the same day (Districts) gets its own match, not the first one's.
    later = district.sub("Rival Aces", "Late Rivals").sub("# 2002", "# 2003")
    post usta_upload_team_path(team), params: { files: [ file(later), file("<p>x</p>") ] }
    assert_match "1 of 2 files saved", response.body
    assert_equal [ "Late Rivals", "Rival Aces" ], team.matches.reload.select { |m| m.match_date.to_date == Date.new(2026, 12, 5) }.map(&:opponent).sort

    # Again: both matches already have line scores, so nothing is replaced.
    post usta_upload_team_path(team), params: { files: [ file(UstaScorecardImportTest::HTML), file(district) ] }
    assert_match "0 of 2 files saved", response.body
    assert_match "already has line scores", response.body
  end

  test "the Schedule tab offers the Scorecard upload to every player on a USTA team" do
    get team_path(@team)
    assert_select "a.cr-usta-cards-btn[href=?]", usta_upload_team_path(@team)
    get usta_upload_team_path(@team)
    assert_select "input[type=file][name='files[]'][multiple]"
  end
end
