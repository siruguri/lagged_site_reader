# Copies plain-text submission content into Action Text. The old column is
# kept (now nullable) so the original text isn't lost.
class MoveSubmissionContentToActionText < ActiveRecord::Migration[8.1]
  class RichText < ActiveRecord::Base
    self.table_name = "action_text_rich_texts"
  end

  class Submission < ActiveRecord::Base
    self.table_name = "submissions"
  end

  def up
    change_column_null :submissions, :content, true

    Submission.find_each do |submission|
      text = ERB::Util.html_escape(submission.content.to_s.gsub(/\r\n?/, "\n"))
      RichText.create!(
        record_type: "Submission",
        record_id: submission.id,
        name: "content",
        body: "<div>#{text.gsub("\n", "<br>")}</div>",
        created_at: submission.created_at,
        updated_at: submission.updated_at
      )
    end
  end

  # Fails if submissions were created after migrating, since their content
  # only exists in Action Text.
  def down
    RichText.where(record_type: "Submission", name: "content").delete_all
    change_column_null :submissions, :content, false
  end
end
