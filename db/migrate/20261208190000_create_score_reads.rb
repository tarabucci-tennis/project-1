# Screenshot reader (Tara, Dec 8 2026): one row per paid read, so the site can
# cap spending (per player per day, per month) and the admin sees the count.
class CreateScoreReads < ActiveRecord::Migration[8.1]
  def change
    create_table :score_reads do |t|
      t.references :user, null: false, foreign_key: true
      t.references :match, null: false, foreign_key: true
      t.string :status, null: false, default: "ok"
      t.text :result_json
      t.integer :input_tokens, default: 0
      t.integer :output_tokens, default: 0
      t.string :model
      t.string :error
      t.timestamps
    end
    add_index :score_reads, :created_at
  end
end
