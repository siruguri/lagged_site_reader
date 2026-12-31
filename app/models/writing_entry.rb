class WritingEntry < ApplicationRecord
  belongs_to :account
  has_rich_text :content
  # Declared before versions, so anchors are removed before the versions they point at.
  has_many :comment_threads, dependent: :destroy
  has_many :versions, class_name: "EntryVersion", dependent: :destroy

  enum :status, { draft: 0, published: 1 }
  enum :visibility, { closed: 0, open: 1 }
  enum :kind, { writing_practice: "writing_practice", journal_entry: "journal_entry" }, validate: true

  validates :title, :content, presence: true

  # Free-form labels typed as #tag in the editor. Anything that isn't a valid tag is dropped.
  # Keep the format in step with writing_entries_tags.js.
  TAG_FORMAT = /\A[a-z0-9_-]{3,}\z/
  normalizes :tags, with: ->(tags) { Array(tags).map { |tag| tag.to_s.downcase }.grep(TAG_FORMAT).uniq }

  # The entries an account can get to, and so comment on. Sharing belongs here.
  def self.accessible_to(account)
    where(account: account)
  end

  # [tag, number of entries using it], most used first. Feeds the editor's suggestions.
  def self.tag_counts
    all.pluck(:tags).flatten.tally.sort_by { |tag, count| [-count, tag] }
  end

  # The entries either side of this one among the account's entries of the same
  # kind, by created_at. The id breaks ties between identical timestamps.
  def previous_entry
    siblings.where("(writing_entries.created_at, writing_entries.id) < (?, ?)", created_at, id)
            .order(created_at: :desc, id: :desc).first
  end

  def next_entry
    siblings.where("(writing_entries.created_at, writing_entries.id) > (?, ?)", created_at, id)
            .order(created_at: :asc, id: :asc).first
  end

  # Journal entries have no versions, and so no comments, which attach to versions.
  def versioned?
    writing_practice?
  end

  def latest_version
    versions.order(:number).last
  end

  # "never" checked in, "changed" since the latest version, or "matches" it.
  def version_state
    latest = latest_version
    return "never" unless latest

    title == latest.title && content.body.to_html == latest.content.body.to_html ? "matches" : "changed"
  end

  # Snapshots the saved entry. Does nothing if the latest version already matches.
  def check_in!(note: nil)
    with_lock do
      next if version_state == "matches"

      versions.create!(
        number: latest_version&.number.to_i + 1,
        title: title,
        content: content.body.to_html,
        note: note.presence
      )
    end
  end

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

  private

  def siblings
    self.class.where(account_id: account_id, kind: kind)
  end
end
