# Kiss My Ace Winter is a USTA Adult 18 & Over team (Tara, Dec 8 2026). The
# My Teams standings show "USTA · <type>" under each team name, and this one
# had no type, unlike the other USTA teams ("Adult 40+", "Adult 18+").
class KissMyAceWinterIsAdult18 < ActiveRecord::Migration[8.1]
  def up
    team = select_one("SELECT id, team_type, league_name FROM tennis_teams WHERE LOWER(name) = 'kiss my ace winter' LIMIT 1")
    return unless team

    id = team["id"].to_i
    # Copied from Kiss My Ace (40 & Over) when the season was set up.
    execute("UPDATE tennis_teams SET team_type = 'Adult 18+' WHERE id = #{id}") unless team["team_type"].to_s.include?("18")
    name = team["league_name"].to_s
    if name.match?(/40\s*(&|and)?\s*over|40\+/i)
      fixed = name.sub(/40\s*(&|and)?\s*over/i, "18 & Over").sub("40+", "18+")
      execute("UPDATE tennis_teams SET league_name = #{connection.quote(fixed)} WHERE id = #{id}")
    end
  end

  def down
  end
end
