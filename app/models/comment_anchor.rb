# Where a thread sits in one version. Offsets count characters of the version's
# text with whitespace collapsed, as worked out in the browser.
class CommentAnchor < ApplicationRecord
  belongs_to :comment_thread
  belongs_to :entry_version

  validates :quote, presence: true, length: { maximum: 5_000 }
  validates :prefix, :suffix, length: { maximum: 100 }
  validates :start_offset, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
