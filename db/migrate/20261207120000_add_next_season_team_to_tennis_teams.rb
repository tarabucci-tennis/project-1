# Database update (Tara, Dec 8 2026): a new season of a USTA team is its own
# team record ("Kiss My Ace" = Spring 2026, "Kiss My Ace Winter" = Winter
# 2026-27). Nothing tied the two together, so the Spring page had no way to
# reach Winter. next_season_team_id says "this team's next season is that
# team"; the team page then opens on the newest season and shows a season
# switch. Nothing is deleted, merged or hidden.
#
# Links Kiss My Ace → Kiss My Ace Winter only when exactly one team has each
# name, and only if the link isn't set yet. Safe to run again.
class AddNextSeasonTeamToTennisTeams < ActiveRecord::Migration[8.1]
  def up
    add_column :tennis_teams, :next_season_team_id, :integer
    add_index :tennis_teams, :next_season_team_id

    TennisTeam.reset_column_information
    spring = TennisTeam.where("LOWER(name) = ?", "kiss my ace").to_a
    winter = TennisTeam.where("LOWER(name) = ?", "kiss my ace winter").to_a
    if spring.size == 1 && winter.size == 1 && spring.first.next_season_team_id.nil?
      spring.first.update_columns(next_season_team_id: winter.first.id)
      say "Kiss My Ace ##{spring.first.id} → next season Kiss My Ace Winter ##{winter.first.id}"
    else
      say "Kiss My Ace seasons not linked (found #{spring.size} spring, #{winter.size} winter)"
    end
  end

  def down
    remove_index :tennis_teams, :next_season_team_id
    remove_column :tennis_teams, :next_season_team_id
  end
end
