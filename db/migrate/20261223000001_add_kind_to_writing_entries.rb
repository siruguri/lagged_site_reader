class AddKindToWritingEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :writing_entries, :kind, :string, null: false, default: "writing_practice"
    add_index :writing_entries, [:account_id, :kind, :created_at]
  end
end
