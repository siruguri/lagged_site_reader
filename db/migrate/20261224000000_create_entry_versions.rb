class CreateEntryVersions < ActiveRecord::Migration[8.1]
  def change
    create_table :entry_versions do |t|
      t.references :writing_entry, null: false, foreign_key: true, index: false
      t.integer :number, null: false
      t.string :title, null: false
      t.string :note
      t.datetime :created_at, null: false
      t.index [ :writing_entry_id, :number ], unique: true
    end
  end
end
