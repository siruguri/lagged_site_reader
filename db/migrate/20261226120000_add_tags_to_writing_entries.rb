class AddTagsToWritingEntries < ActiveRecord::Migration[8.1]
  def change
    add_column :writing_entries, :tags, :json, null: false, default: []
  end
end
