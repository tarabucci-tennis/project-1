require "test_helper"

# Kiss My Ace Winter's USTA refresh loop (Tara, Dec 1 2026): the captain
# re-uploads TennisLink's Team Summary ("Send To Excel") and this season's
# scores appear, with no duplicates, however many times it's uploaded.
class UstaRefreshLoopTest < ActionDispatch::IntegrationTest
  # Same layout as TennisLink's Team Summary export. Made-up numbers.
  def summary_html(rows)
    cells = rows.map { |d, opp, pts| "<td>#{d}</td><td></td><td>#{opp}</td><td>#{pts}</td>" }
    match_rows = cells.each_slice(2).map { |pair| "<tr>#{pair.join}</tr>" }.join
    <<~HTML
      <table>
        <tr><td>Section</td><td>District/Area</td><td>League</td><td>Flight/SubFlight</td></tr>
        <tr><td>USTA/MIDDLE STATES</td><td>PHILADELPHIA</td><td>Adult 40 &amp; Over Winter</td><td>4.0 Women / Sub-Flight 1</td></tr>
        <tr><td>Captain</td><td>Co-Captain</td><td>Facility</td><td>League Date</td></tr>
        <tr><td>Cap Tain</td><td></td><td>Bryn Mawr Racquet Club4 N WARNER AVE</td><td>11/02/2026 - 03/31/2027 Flight Date</td></tr>
      </table>
      <table>
        <tr><th>Team Name</th><th>Matches Played</th><th>Points*</th><th>Sets Won</th><th>Sets Lost</th><th>Games Won</th><th>Games Lost</th><th>* Games Won %</th></tr>
        <tr><td>Kiss My Ace Winter</td><td>2</td><td>20</td><td>10</td><td>6</td><td>80</td><td>66</td><td>54.79%</td></tr>
        <tr><td>Ball Busters</td><td>2</td><td>12</td><td>6</td><td>10</td><td>66</td><td>80</td><td>45.21%</td></tr>
        <tr><td></td></tr>
        <tr><td>Team Matches</td></tr>
        <tr><td>Date</td><td></td><td>Opponent</td><td>Points</td><td>Date</td><td></td><td>Opponent</td><td>Points</td></tr>
        #{match_rows}
        <tr><td></td><td>R-Rescheduled</td></tr>
        <tr><td>Players</td></tr>
        <tr><td>Player Name</td><td>NTRP</td><td>Player Name</td><td>NTRP</td></tr>
        <tr><td>Cap Tain</td><td>4</td><td>Pla Yer</td><td>4</td></tr>
        <tr><td></td></tr>
      </table>
    HTML
  end

  EASTERN = ActiveSupport::TimeZone["Eastern Time (US & Canada)"]

  setup do
    # The preview holds the file in the cache until Save; tests normally have none.
    @original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    @captain = User.create!(name: "Cap Tain", email: "kmaw-cap@example.com", password: "tennis-123", ntrp_rating: 4.0)
    @team = TennisTeam.create!(user: @captain, name: "Kiss My Ace Winter", league_category: "USTA",
                               league_name: "USTA", season_name: "Winter 2026-27")
    TeamMembership.create!(user: @captain, tennis_team: @team, role: "captain")
    @player = User.create!(name: "Pla Yer", email: "kmaw-player@example.com", password: "tennis-123", ntrp_rating: 4.0)
    TeamMembership.create!(user: @player, tennis_team: @team, role: "player")

    # The schedule as a captain typed it into the calendar (no scores possible).
    @team.team_events.create!(kind: "match", title: "Kiss My Ace Winter vs Ball Busters (Away)",
                              event_date: Date.new(2026, 11, 3), start_time: "7:00 PM", location: "Ball Club")
    # And one real match, already scored by hand on Court Report.
    @scored = @team.matches.create!(match_date: Time.zone.local(2026, 11, 10, 19), opponent: "Smashers",
                                    score_summary: "15-9", result: "win")
    @rows = [
      [ "11/3/2026", "Ball Busters", "Confirmed by 48 hr rule 12-12 Tied" ],
      [ "11/10/2026", "Smashers", "Confirmed 15-9 Won" ],
      [ "11/17/2026", "Love Hurts", "Confirmed 8-16 Lost" ],
      [ "12/15/2026", "Ball Busters", "Not Played" ]
    ]
  end

  teardown { Rails.cache = @original_cache }

  def sign_in(u) = post(session_path, params: { email: u.email, password: "tennis-123" })

  def upload(html)
    file = Rack::Test::UploadedFile.new(StringIO.new(html), "application/vnd.ms-excel", original_filename: "TeamSummary.xls")
    post usta_upload_team_path(@team), params: { file: file }
    assert_response :success
    token = response.body[/name="token" value="([0-9a-f]+)"/, 1]
    assert token, "preview should carry a token"
    post usta_upload_confirm_team_path(@team), params: { token: token }
    assert_response :redirect
    follow_redirect!
  end

  test "first upload: scores appear, calendar copies become the matches, nothing doubled" do
    travel_to EASTERN.local(2026, 12, 1, 12) do
      sign_in(@captain)
      upload(summary_html(@rows))

      matches = @team.matches.reload.order(:match_date).to_a
      assert_equal [ "Ball Busters", "Smashers", "Love Hurts", "Ball Busters" ], matches.map(&:opponent)
      assert_equal [ "tie", "win", "loss", nil ], matches.map(&:result)
      assert_equal [ "12-12", "15-9", "8-16", nil ], matches.map(&:score_summary)
      # The 11/3 calendar entry became that match (its time and place kept).
      assert_equal 0, @team.team_events.count
      assert_equal "7:00 PM", matches.first.match_time
      assert_equal "Ball Club", matches.first.location
      assert_equal "away", matches.first.home_away
      # The hand-entered 11/10 match was reused, not doubled.
      assert_equal @scored.id, matches.second.id

      assert_match "3 new, 1 updated, 0 already up to date", response.body
      assert_select ".cr-usta-refresh", text: /Last Team Summary upload\s+Dec 1, 12:00 PM/
    end
  end

  test "uploading the same file again changes nothing and says so" do
    travel_to EASTERN.local(2026, 12, 1, 12) do
      sign_in(@captain)
      upload(summary_html(@rows))
      assert_no_difference -> { @team.matches.count } do
        upload(summary_html(@rows))
      end
      assert_match "0 new, 0 updated, 4 already up to date", response.body
    end
  end

  test "a later upload updates a changed score and lists played matches still missing scores" do
    travel_to EASTERN.local(2026, 12, 1, 12) do
      sign_in(@captain)
      upload(summary_html(@rows))
    end
    travel_to EASTERN.local(2026, 12, 20, 12) do
      rows = @rows.dup
      rows[2] = [ "11/17/2026", "Love Hurts", "Confirmed by League Coordinator 10-14 Lost" ]
      upload(summary_html(rows))
      assert_match "0 new, 1 updated, 3 already up to date", response.body
      assert_equal "10-14", @team.matches.find_by(opponent: "Love Hurts").score_summary
      # 12/15 has been played but TennisLink has no score for it yet.
      assert_select ".cr-usta-refresh-missing li", text: /Dec 15.*Ball Busters/
    end
  end

  test "players see the last upload time but no upload button" do
    travel_to EASTERN.local(2026, 12, 1, 12) do
      sign_in(@captain)
      upload(summary_html(@rows))
      delete session_path
      sign_in(@player)
      get team_path(@team)
      assert_select ".cr-usta-refresh", text: /Last Team Summary upload/
      assert_select ".cr-usta-refresh form", count: 0
    end
  end

  test "other USTA teams are untouched: no strip, calendar entries kept, old message" do
    @team.update!(name: "Pour Decisions")
    travel_to EASTERN.local(2026, 12, 1, 12) do
      sign_in(@captain)
      upload(summary_html(@rows).gsub("Kiss My Ace Winter", "Pour Decisions"))
      assert_equal 1, @team.team_events.count
      assert_nil @team.reload.usta_summary_uploaded_at
      assert_match "USTA standings, scores and ratings updated.", response.body
      assert_select ".cr-usta-refresh", count: 0
    end
  end
end
