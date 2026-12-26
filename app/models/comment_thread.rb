# One conversation about a passage of an entry.
class CommentThread < ApplicationRecord
  belongs_to :writing_entry
  has_many :anchors, class_name: "CommentAnchor", dependent: :destroy
  has_many :comments, -> { order(:created_at, :id) }, dependent: :destroy

  enum :status, { open: "open", resolved: "resolved" }, validate: true

  def self.start!(version:, author:, anchor:, body:)
    transaction do
      thread = create!(writing_entry: version.writing_entry)
      thread.anchors.create!(anchor.merge(entry_version: version))
      thread.comments.create!(account: author, body: body)
      thread
    end
  end

  # Only threads on the latest version take replies and status changes.
  def writable?
    anchors.exists?(entry_version: writing_entry.latest_version)
  end
end
