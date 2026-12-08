require "test_helper"

# Any player uploads their own TennisLink "Individual Player Record" file
# (Send To Excel) and their USTA matches appear on their own profile
# (Tara, Dec 8 2026: "share with my new users how to upload ... scores from
# USTA onto their player profile").
class UstaPlayerUploadTest < ActionDispatch::IntegrationTest
  # Same layout as TennisLink's Individual Result "Send To Excel" file, made-up data.
  def results_html(player, rows)
    body = rows.map do |id, date, type, w1, w2, l1, l2, score|
      <<~ROW
        <tr><td><a href="#">#{id} </a></td><td>#{date}</td><td>#{type}</td>
        <td id="tdIndvWinner1Name">#{w1}</td><td id="tdIndvWinner2Name">#{w2}</td>
        <td id="tdIndvLoser1Name">#{l1}</td><td id="tdIndvLoser2Name">#{l2}</td>
        <td>#{score}</td><td>4.0 </td></tr>
      ROW
    end.join
    <<~HTML
      <table>
        <tr><td>Player Name</td></tr><tr><td>#{player}</td></tr>
        <tr><td class="bottom">USTA/MIDDLE STATES</td><td class="bottom">PHILADELPHIA</td><td colspan="3">Adult 40 &amp; Over Women 4.0</td></tr>
        #{body}
      </table>
    HTML
  end

  ROWS = [
    [ "1012000001", "04/14/2026", "#1 Doubles", "Jane Tester", "Amy Partner", "Opp One", "Opp Two", "6-3, 6-4" ],
    [ "1012000002", "04/21/2026", "#2 Doubles", "Opp Three", "Opp Four", "Jane Tester", "Amy Partner", "6-2, 3-6, 1-0(8)" ]
  ].freeze

  def upload(html, name: "IndividualPlayerRecord.xls")
    file = Rack::Test::UploadedFile.new(StringIO.new(html), "application/vnd.ms-excel", original_filename: name)
    post profile_usta_results_path, params: { file: file }
  end

  setup do
    @jane = User.create!(name: "Jane Tester", email: "jane-usta@example.com", password: "tennis-123")
    post session_path, params: { email: @jane.email, password: "tennis-123" }
  end

  test "the guide page shows the steps and the upload box to any signed-in player" do
    get profile_usta_results_path
    assert_response :success
    assert_select "h1", text: "Add your USTA matches"
    assert_select ".cr-ur-step", 4
    assert_match "Send To Excel", response.body
    assert_select "input[type=file][name=file]"

    get profile_path
    assert_select "a[href=?]", profile_usta_results_path, text: "Add USTA matches"
  end

  test "a player's USTA matches land on their own profile, and re-uploading adds only new ones" do
    upload(results_html("Jane Tester", ROWS))
    assert_redirected_to profile_path(anchor: "league-history")
    assert_match "2 new", flash[:notice]

    rows = @jane.player_matches.where(source: "usta").order(:played_on).to_a
    assert_equal 2, rows.size
    won, lost = rows
    assert_equal [ "win", "1D", "Amy Partner", "Opp One / Opp Two" ], [ won.result, won.line_label, won.partner, won.opponents ]
    assert_equal [ "loss", "2D" ], [ lost.result, lost.line_label ]
    assert_equal 2, UstaLine.count, "the Ratings history gets the lines too"

    follow_redirect!
    assert_select "#league-history", text: /Opp One \/ Opp Two/
    assert_select "#league-history", text: /USTA/

    # The newest file has one more match: only that one is added.
    upload(results_html("Jane Tester", ROWS + [
      [ "1012000003", "04/28/2026", "#1 Singles", "Jane Tester", "", "Opp Five", "", "6-0, 6-1" ]
    ]))
    assert_match "1 new", flash[:notice]
    assert_equal 3, @jane.player_matches.where(source: "usta").count
    assert_equal "1S", @jane.player_matches.find_by(source_key: "1012000003-#1 Singles").line_label

    upload(results_html("Jane Tester", ROWS))
    assert_match "already up to date", flash[:notice]
  end

  test "someone else's file is refused" do
    upload(results_html("Opp Three", ROWS.map { |r| r.map { |c| c == "Jane Tester" ? "Opp Three" : c } }))
    assert_redirected_to profile_usta_results_path
    assert_match "Opp Three", flash[:alert]
    assert_equal 0, @jane.player_matches.count
  end

  test "a nickname with the same last name and first initial still counts as yours" do
    assert UstaPlayerResultsImport.same_person?("Jaclyn Groenen", "Jaci Groenen")
    assert_not UstaPlayerResultsImport.same_person?("Jaclyn Groenen", "Jody Staples")
    assert_not UstaPlayerResultsImport.same_person?("Helen Lee", "Helen He")
  end

  test "a file that isn't an Individual Player Record says how to get the right one" do
    upload("<html><body>Hello</body></html>")
    assert_redirected_to profile_usta_results_path
    assert_match "Individual Player Record", flash[:alert]
  end

  test "a USTA match already entered on a Court Report team is counted once" do
    owner = User.create!(name: "Team Owner", email: "usta-owner@example.com")
    team = owner.tennis_teams.create!(name: "Test Aces", league_category: "USTA", league_name: "Adult 40 & Over")
    match = team.matches.create!(match_date: Time.zone.local(2026, 4, 14, 18), opponent: "Rivals")
    line = match.match_lines.create!(line_type: "doubles", position: 1, result: "win", set1_score: "6-3", set2_score: "6-4")
    line.match_line_players.create!(user: @jane)

    upload(results_html("Jane Tester", ROWS))
    record = PlayerRecord.new(@jane.reload)
    assert_equal 2, record.entries.size, "4/14 from the team, 4/21 from the file"
    assert_equal [ :court_report, :league_site ], record.entries.map(&:source)
  end
end
