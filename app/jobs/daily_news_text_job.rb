# frozen_string_literal: true

# Sidekiq-scheduled daily warm-up of news text: asks NewsFeedFetcher for each
# source's snapshot, which fetches and stores today's feed if it isn't stored
# yet. A failing source is logged and skipped; the rest still run.
#
# Wired into a cron-style schedule via config/sidekiq.yml.
class DailyNewsTextJob
  include Sidekiq::Job
  sidekiq_options queue: "default", retry: 3

  SOURCES = %w[nyt_home nyt_world nyt_arts nyt_science wapo_national wsj_world].freeze

  def perform
    logger = Sidekiq.logger

    SOURCES.each do |source|
      snapshot = NewsFeedFetcher.new(source).snapshot
      logger.info "News text: #{source} has #{snapshot.items_count} items for #{snapshot.fetched_on}"
    rescue NewsFeedFetcher::Error => e
      logger.error "News text: #{source} failed: #{e.message}"
    end
  end
end
