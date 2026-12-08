require "test_helper"

# The opponent pop-up on the team page (tap "Frog Hollow Platinum") reads the
# opponent's roster live from its league site. The web fetch hands back raw
# bytes, so a roster with an accented name or a curly apostrophe ("Zoë",
# "O’Brien") used to crash the pop-up with a server error (Dec 7 2026).
class OpponentRosterPopupTest < ActionDispatch::IntegrationTest
  ROSTER_HTML = <<~HTML.freeze
    <table class="team_roster_table">
      <tr><th class="player_col">Players</th></tr>
      <tr><td>1 <a href="#">Zoë Platt</a> (C)</td><td>4.0</td><td>3</td><td>1</td><td>0</td></tr>
      <tr><td>2 <a href="#">Kate O’Brien</a></td><td>3.5</td><td>2</td><td>2</td><td>0</td></tr>
    </table>
  HTML

  setup do
    @user = User.create!(name: "Pop Up Player", email: "popup@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: @user, name: "Advantage Us Test", league_category: "Local")
    TeamMembership.create!(user: @user, tennis_team: @team, role: "player")
    @opp = @team.division_teams.create!(name: "Frog Hollow Platinum",
                                        source_url: "https://buxmont.tenniscores.com/?team=frog")
    Rails.cache.clear
  end

  def sign_in(user)
    post session_path, params: { email: user.email, password: "tennis-123" }
  end

  test "a roster with accented names loads instead of a server error" do
    raw = ROSTER_HTML.dup.force_encoding(Encoding::BINARY) # what the web fetch returns
    TenniscoresRoster.class_eval { alias_method :__orig_fetch, :fetch }
    TenniscoresRoster.define_method(:fetch) { |_url| raw.dup }

    sign_in(@user)
    get roster_team_division_team_path(@team, @opp)

    assert_response :success
    assert_includes response.body, "Zoë Platt"
    assert_includes response.body, "Kate O’Brien"
  ensure
    TenniscoresRoster.class_eval do
      alias_method :fetch, :__orig_fetch
      remove_method :__orig_fetch
    end
  end
end
