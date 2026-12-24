class RenameSubmissionsToWritingEntries < ActiveRecord::Migration[8.1]
  def up
    rename_table :submissions, :writing_entries
    rename_record_type from: "Submission", to: "WritingEntry"
  end

  def down
    rename_record_type from: "WritingEntry", to: "Submission"
    rename_table :writing_entries, :submissions
  end

  private

  # Action Text finds an entry's content by class name, so it has to follow the rename.
  def rename_record_type(from:, to:)
    execute <<~SQL
      UPDATE action_text_rich_texts
      SET record_type = #{connection.quote(to)}
      WHERE record_type = #{connection.quote(from)}
    SQL
  end
end
