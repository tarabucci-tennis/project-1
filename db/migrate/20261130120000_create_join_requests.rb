# "Ask to join" from Find a Team (Tara, Nov 30 2026): a stranger no longer joins a
# team on the spot; a captain approves or declines. Join links captains send still
# work instantly.
class CreateJoinRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :join_requests do |t|
      t.references :user, null: false, foreign_key: true
      t.references :tennis_team, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.integer :decided_by_id
      t.datetime :decided_at
      t.timestamps
    end
    add_index :join_requests, [ :user_id, :tennis_team_id ], unique: true
  end
end
