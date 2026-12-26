# A frozen snapshot of a writing entry, made by checking it in.
class EntryVersion < ApplicationRecord
  belongs_to :writing_entry
  has_rich_text :content
  has_many :comment_anchors, dependent: :destroy

  # Threads on this version, in the order their passages appear.
  def anchored_threads
    comment_anchors.order(:start_offset, :id).includes(comment_thread: { comments: { account: :profile } })
  end

  validates :title, :content, presence: true
  validates :number, presence: true, uniqueness: { scope: :writing_entry_id }

  before_update { raise ActiveRecord::ReadOnlyRecord }

  def to_param
    number.to_s
  end
end
