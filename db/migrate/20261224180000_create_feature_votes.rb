class CreateFeatureVotes < ActiveRecord::Migration[8.1]
  # Private thumbs up or down on features (Tara, Dec 24 2026): one answer per
  # player per feature, read by admins on /admin/feedback. Adds only.
  def change
    create_table :feature_votes do |t|
      t.references :user, null: false, foreign_key: true
      t.string :feature, null: false
      t.boolean :liked, null: false
      t.timestamps
    end
    add_index :feature_votes, [ :user_id, :feature ], unique: true
  end
end
