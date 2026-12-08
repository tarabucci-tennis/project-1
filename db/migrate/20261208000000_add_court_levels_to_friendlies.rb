# Levels per court (Tara, Dec 8 2026): the organizer sets a level for each
# court ("Court 1 = 4.0, Courts 2–3 = 3.5"), saved as a JSON list in court
# order; a blank entry means any level. Used when level_mode is "courts".
class AddCourtLevelsToFriendlies < ActiveRecord::Migration[8.1]
  def change
    add_column :friendlies, :court_levels, :text
  end
end
