class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comment_threads do |t|
      t.references :writing_entry, null: false, foreign_key: true
      t.string :status, null: false, default: "open"
      t.timestamps
    end

    create_table :comment_anchors do |t|
      t.references :comment_thread, null: false, foreign_key: true, index: false
      t.references :entry_version, null: false, foreign_key: true
      t.text :quote, null: false
      t.string :prefix, null: false, default: ""
      t.string :suffix, null: false, default: ""
      t.integer :start_offset, null: false
      t.datetime :created_at, null: false
      t.index [ :comment_thread_id, :entry_version_id ], unique: true
    end

    create_table :comments do |t|
      t.references :comment_thread, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
    end
  end
end
