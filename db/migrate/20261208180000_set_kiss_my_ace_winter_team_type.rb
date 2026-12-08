# Kiss My Ace Winter is a USTA Adult 18 & Over team (Tara, Dec 8 2026). My Teams
# shows team_type next to "USTA" under the team name, like the other USTA teams,
# but this team had none. Data-only: touches one team, and only if its type
# doesn't already say 18 & Over. Safe to run again.
class SetKissMyAceWinterTeamType < ActiveRecord::Migration[8.1]
  def up
    teams = select_rows("SELECT id, team_type FROM tennis_teams WHERE LOWER(TRIM(name)) = 'kiss my ace winter'")
    return unless teams.size == 1

    id, type = teams.first
    return if type.to_s.include?("18")

    execute "UPDATE tennis_teams SET team_type = #{connection.quote('Adult 18 & Over')} WHERE id = #{id.to_i}"
  end

  def down
    # Leave the type in place; it's correct data.
  end
end
