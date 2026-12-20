require "test_helper"
require Rails.root.join("db/migrate/20261220120000_post_usta_lineups_jan_7").to_s

# Data update (Tara, Dec 20 2026): the Kiss My Ace Winter Jan 7 lineup is
# posted on the site.
class PostUstaLineupsJan7Test < ActiveSupport::TestCase
  setup do
    @tara = User.create!(name: "Tara Bucci", email: "tarabucci@gmail.com", password: "tennis-123")
    @kma = TennisTeam.create!(user: @tara, name: "Kiss My Ace Winter", league_category: "USTA",
                              league_name: "USTA Adult 18 & Over")
    TeamMembership.create!(user: @tara, tennis_team: @kma, role: "player")
    @lynn = User.create!(name: "Lynn Sundblad")
    TeamMembership.create!(user: @lynn, tennis_team: @kma, role: "player")
  end

  def run_update
    ActiveRecord::Migration.suppress_messages { PostUstaLineupsJan7.new.up }
  end

  def lineup_names(match)
    match.lineup.lineup_slots.includes(:user).order(:line_type, :position, :id).map { |s| [ s.line_type, s.position, s.user.name ] }
  end

  test "fills the Jan 7 match already on the schedule with the posted lineup" do
    jan7 = @kma.matches.create!(match_date: Time.zone.local(2027, 1, 7, 12), opponent: "Ringers", home_away: "away")
    run_update
    assert_equal 1, @kma.matches.count
    names = lineup_names(jan7.reload)
    assert_includes names, [ "singles", 1, "Tara Bucci" ]
    assert_includes names, [ "doubles", 2, "Lynn Sundblad" ]
    assert_includes names, [ "doubles", 3, "Rebecca Feinberg" ]
    assert_equal 7, names.size
    assert jan7.lineup.published?
    assert jan7.lineup.lineup_slots.all?(&:confirmed?)
    assert_nil jan7.time_label, "TennisLink's 4:00 AM is not used"
    assert_equal 1, User.where(name: "Lynn Sundblad").count
  end

  test "adds the match if it's missing" do
    run_update
    m = @kma.matches.sole
    assert_equal "Ringers", m.opponent
    assert m.location.start_with?("HPTA-Riverside")
  end

  test "a lineup the captain already set is left alone, and running twice changes nothing" do
    jan7 = @kma.matches.create!(match_date: Time.zone.local(2027, 1, 7, 12), opponent: "Ringers")
    jan7.create_lineup!(published: true, published_at: Time.current)
      .lineup_slots.create!(line_type: "doubles", position: 1, user: @lynn, confirmation: "confirmed")
    run_update
    run_update
    assert_equal [ [ "doubles", 1, "Lynn Sundblad" ] ], lineup_names(jan7.reload)
  end
end
