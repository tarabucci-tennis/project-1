# Courts available + group by level (Tara, Dec 7 2026). max_courts: how many
# courts the organizer booked (blank = no limit, courts come from the names).
# level_mode: "any" (mix everyone, the old way), "same" (one level per court)
# or "adjacent" (neighbouring levels can mix, e.g. 3.5 with 4.0).
# friendly_spots.level: a level the organizer sets for a player (guests have
# no rating); blank = use the player's USTA rating from their account.
class AddCourtsAndLevelsToFriendlies < ActiveRecord::Migration[8.1]
  def change
    add_column :friendlies, :max_courts, :integer
    add_column :friendlies, :level_mode, :string, null: false, default: "any"
    add_column :friendly_spots, :level, :decimal, precision: 2, scale: 1
  end
end
