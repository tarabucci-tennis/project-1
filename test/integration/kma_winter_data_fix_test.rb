require "test_helper"
require Rails.root.join("db/migrate/20261208184500_remove_andrea_from_kiss_my_ace_winter")

class KmaWinterDataFixTest < ActiveSupport::TestCase
  test "removes only Andrea's spot on Kiss My Ace Winter" do
    owner = User.create!(name: "Owner Person", email: "owner-kma@example.com")
    team  = TennisTeam.create!(name: "Kiss My Ace Winter", user: owner, league_category: "USTA")
    other = TennisTeam.create!(name: "Other Team", user: owner, league_category: "USTA")
    andrea = User.create!(name: "Andrea Helper")
    tara   = User.create!(name: "Tara Test")
    TeamMembership.create!(user: tara, tennis_team: team, role: "captain")
    TeamMembership.create!(user: andrea, tennis_team: team, role: "player")
    TeamMembership.create!(user: andrea, tennis_team: other, role: "player")

    ActiveRecord::Migration.suppress_messages do
      RemoveAndreaFromKissMyAceWinter.new.up
    end

    assert_not TeamMembership.exists?(user: andrea, tennis_team: team)
    assert TeamMembership.exists?(user: andrea, tennis_team: other)
    assert TeamMembership.exists?(user: tara, tennis_team: team)
    assert User.exists?(andrea.id)
  end
end
