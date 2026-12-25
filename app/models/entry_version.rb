# A frozen snapshot of a writing entry, made by checking it in.
class EntryVersion < ApplicationRecord
  belongs_to :writing_entry
  has_rich_text :content

  validates :title, :content, presence: true
  validates :number, presence: true, uniqueness: { scope: :writing_entry_id }

  before_update { raise ActiveRecord::ReadOnlyRecord }

  def to_param
    number.to_s
  end
end
