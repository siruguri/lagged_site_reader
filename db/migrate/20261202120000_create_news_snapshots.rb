class CreateNewsSnapshots < ActiveRecord::Migration[8.1]
  def change
    create_table :news_snapshots do |t|
      t.string :source, null: false
      t.string :feed_url, null: false
      t.date :fetched_on, null: false
      t.integer :items_count, null: false, default: 0
      t.text :text, null: false
      t.timestamps
    end
    add_index :news_snapshots, [:source, :fetched_on], unique: true
  end
end
