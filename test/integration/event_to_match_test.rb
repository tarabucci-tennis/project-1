require "test_helper"

# Captains turn a calendar entry into a real match so it can get a score.
class EventToMatchTest < ActionDispatch::IntegrationTest
  setup do
    @captain = User.create!(name: "E2M Cap", email: "e2m-cap@example.com", password: "tennis-123")
    @player = User.create!(name: "E2M Player", email: "e2m-player@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @captain, name: "Over Served", league_category: "Local", league_name: "Bux-Mont")
    TeamMembership.create!(user: @captain, tennis_team: @team, role: "captain")
    TeamMembership.create!(user: @player, tennis_team: @team, role: "player")
    @event = @team.team_events.create!(title: "Over Served vs Smashers", kind: "Match",
                                       event_date: @date = Date.current + 7, start_time: "6:30 PM",
                                       location: "Legacy Tennis", notes: "Bring balls")
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "captain sees the button and the event becomes a match with the same details" do
    sign_in(@captain)
    get team_path(@team)
    assert_select "form[action='#{make_match_team_event_path(@team, @event)}']"

    assert_difference -> { @team.matches.count } => 1, -> { @team.team_events.count } => -1 do
      post make_match_team_event_path(@team, @event)
    end
    match = @team.matches.last
    assert_redirected_to edit_team_match_path(@team, match)
    assert_equal "Smashers", match.opponent
    assert_equal Time.zone.local(@date.year, @date.month, @date.day, 18, 30), match.match_date
    assert_equal "6:30 PM", match.match_time
    assert_equal "Legacy Tennis", match.location
    assert_equal "Bring balls", match.notes
  end

  test "players don't see the button and can't convert" do
    sign_in(@player)
    get team_path(@team)
    assert_select "form[action='#{make_match_team_event_path(@team, @event)}']", count: 0

    assert_no_difference -> { @team.matches.count } do
      post make_match_team_event_path(@team, @event)
    end
    assert TeamEvent.exists?(@event.id)
  end

  test "opponent and time parsing" do
    assert_equal "Smashers", TeamEventsController.opponent_from("vs. Smashers", "Over Served")
    assert_equal "Kinetix Deuces Wild", TeamEventsController.opponent_from("Kinetix Deuces Wild", "Over Served")
    assert_equal "Smashers", TeamEventsController.opponent_from("Over Served v Smashers", "Over Served")
    assert_equal Time.zone.local(2026, 11, 19, 12), TeamEventsController.match_time_for(Date.new(2026, 11, 19), "Morning")
    assert_equal Time.zone.local(2026, 11, 19, 19), TeamEventsController.match_time_for(Date.new(2026, 11, 19), "7 PM")
  end

  test "a league game added to the calendar becomes a real match right away" do
    sign_in(@captain)
    assert_difference -> { @team.matches.count } => 1, -> { @team.team_events.count } => 0 do
      post team_events_path(@team), params: { event_date: Date.current + 3, kind: "other", kind_other: "Match",
                                              title: "Over Served vs Net Results (Away)", start_time: "7 PM" }
    end
    match = @team.matches.order(:id).last
    assert_equal "Net Results", match.opponent
    assert_equal "away", match.home_away
    assert_match "Match vs Net Results added", flash[:notice]
  end

  test "friendlies, clinics, round robins and dinners stay calendar entries" do
    sign_in(@captain)
    assert_no_difference -> { @team.matches.count } do
      post team_events_path(@team), params: { event_date: Date.current + 3, kind: "friendly", title: "Over Served vs Smashers" }
      post team_events_path(@team), params: { event_date: Date.current + 3, kind: "clinic" }
      post team_events_path(@team), params: { event_date: Date.current + 3, kind: "other", kind_other: "Round robin", title: "vs Aces" }
      post team_events_path(@team), params: { event_date: Date.current + 3, kind: "other", kind_other: "Team dinner" }
    end
  end

  test "should_be_match? rules" do
    ev = ->(kind, title) { @team.team_events.new(kind: kind, title: title, event_date: Date.current) }
    assert ev.call("Match", "Over Served vs Smashers").should_be_match?
    assert ev.call("Match", "Smashers").should_be_match?
    assert ev.call("Tournament", "@ Smashers").should_be_match?
    assert_not ev.call("friendly", "Over Served vs Smashers").should_be_match?
    assert_not ev.call("Lesson", "Lesson with Joe").should_be_match?
    assert_not ev.call("Round Robin", "Round robin vs Aces").should_be_match?
  end

  test "data update turns existing calendar games into matches and skips duplicates" do
    require Rails.root.join("db/migrate/20261211150000_calendar_games_become_matches")
    dup_date = Date.current - 2
    dup = @team.team_events.create!(title: "Over Served vs Aces", kind: "Match", event_date: dup_date)
    @team.matches.create!(opponent: "Aces", match_date: Time.zone.local(dup_date.year, dup_date.month, dup_date.day, 18))
    dinner = @team.team_events.create!(title: "Team dinner", kind: "Team dinner", event_date: Date.current + 1)

    assert_difference -> { @team.matches.count } => 1 do
      ActiveRecord::Migration.suppress_messages { CalendarGamesBecomeMatches.new.up }
    end
    assert_not TeamEvent.exists?(@event.id)
    assert TeamEvent.exists?(dup.id)
    assert TeamEvent.exists?(dinner.id)
    assert_equal "Smashers", @team.matches.order(:id).last.opponent
  end
end
