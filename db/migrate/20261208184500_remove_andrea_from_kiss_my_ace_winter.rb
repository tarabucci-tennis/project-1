# Tara (Dec 8 2026): Andrea is not on Kiss My Ace Winter (she helps with the
# site), so take her off that team's roster. Removes only her roster spot on
# this one team: her account and her other teams are untouched. Skips unless
# there is exactly one such team and exactly one roster spot whose player's
# name starts with "Andrea" and who is not a captain. Safe to run again.
class RemoveAndreaFromKissMyAceWinter < ActiveRecord::Migration[8.1]
  def up
    teams = select_values("SELECT id FROM tennis_teams WHERE LOWER(TRIM(name)) = 'kiss my ace winter'")
    return unless teams.size == 1

    rows = select_values(<<~SQL)
      SELECT tm.id FROM team_memberships tm
      JOIN users u ON u.id = tm.user_id
      WHERE tm.tennis_team_id = #{teams.first.to_i}
        AND LOWER(TRIM(u.name)) LIKE 'andrea%'
        AND tm.role NOT IN ('captain', 'co_captain', 'co-captain')
    SQL
    return unless rows.size == 1

    execute "DELETE FROM team_memberships WHERE id = #{rows.first.to_i}"
  end

  def down
    # Not restored: she was never on this team.
  end
end
