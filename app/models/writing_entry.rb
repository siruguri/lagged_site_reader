class WritingEntry < ApplicationRecord
  belongs_to :account
  has_rich_text :content

  enum :status, { draft: 0, published: 1 }
  enum :visibility, { closed: 0, open: 1 }
  enum :kind, { writing_practice: "writing_practice", journal_entry: "journal_entry" }, validate: true

  validates :title, :content, presence: true

  def word_count
    content.to_plain_text.split.size
  end

  def typing_duration_label
    seconds = typing_duration_seconds.to_i
    return "—" if seconds <= 0

    hours, rem = seconds.divmod(3600)
    minutes, secs = rem.divmod(60)
    parts = []
    parts << "#{hours}h" if hours.positive?
    parts << "#{minutes}m" if minutes.positive?
    parts << "#{secs}s" if secs.positive? && hours.zero?
    parts.join(" ")
  end
end
