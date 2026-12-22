# frozen_string_literal: true

# One day's worth of headline + summary text from a single news feed.
# Written by DailyNewsTextJob; unique per (source, fetched_on).
class NewsSnapshot < ApplicationRecord
  validates :source, :feed_url, :fetched_on, :text, presence: true
  validates :fetched_on, uniqueness: { scope: :source }
end
