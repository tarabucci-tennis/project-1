require "test_helper"

# Signing up with a roster player's name does NOT take over her spot any more
# (Tara, Nov 30 2026: anyone could type "Helen Lee" and get Helen's teams).
# A captain links them by approving "Ask to join" (see JoinRequestsTest).
class SignupClaimsRosterTest < ActionDispatch::IntegrationTest
  setup do
    owner = User.create!(name: "Ada Owner", email: "claim-owner@example.com", password: "tennis-123")
    @team = TennisTeam.create!(user: owner, name: "Claim Aces", league_category: "USTA", league_name: "USTA")
  end

  def roster(name)
    u = User.create!(name: name)
    TeamMembership.create!(user: u, tennis_team: @team, role: "player")
    u
  end

  def sign_up(name, email)
    get signup_path
    started = css_select("input[name=form_started]").first["value"]
    travel 10.seconds do
      post signup_path, params: { name: name, email: email, password: "tennis-123",
                                  password_confirmation: "tennis-123", form_started: started }
    end
  end

  test "signing up with a roster player's name makes a new account and leaves her spot alone" do
    entry = roster("Jody Staples")
    assert_difference "User.count", 1 do
      sign_up("jody staples", "stranger@example.com")
    end
    entry.reload
    assert_nil entry.email
    assert_nil entry.password_digest
    newbie = User.find_by(email: "stranger@example.com")
    assert_not_includes newbie.member_teams, @team
  end
end
