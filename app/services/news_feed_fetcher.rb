# frozen_string_literal: true

require "net/http"

# Returns today's headline + summary text for a named news source, backed by a
# NewsSnapshot row per source per day: if today's snapshot exists it's returned
# as-is, otherwise the source's RSS/Atom feed is fetched and today's snapshot
# is created from it.
#
# Feed parsing is format agnostic: namespaces are stripped and items are found
# as either <item> (RSS) or <entry> (Atom), so any news site's feed works.
#
#   NewsFeedFetcher.new("nyt_home").snapshot  # => NewsSnapshot
#   NewsFeedFetcher.new("nyt_home").text      # => "Title — summary\n..."
class NewsFeedFetcher
  class Error < StandardError; end

  FEEDS = {
    "nyt_home"      => "https://rss.nytimes.com/services/xml/rss/nyt/HomePage.xml",
    "nyt_world"     => "https://rss.nytimes.com/services/xml/rss/nyt/World.xml",
    "nyt_arts"      => "https://rss.nytimes.com/services/xml/rss/nyt/Arts.xml",
    "nyt_science"   => "https://rss.nytimes.com/services/xml/rss/nyt/Science.xml",
    "wapo_national" => "https://feeds.washingtonpost.com/rss/national",
    "wsj_world"     => "https://feeds.a.dj.com/rss/RSSWorldNews.xml"
  }.freeze

  Item = Data.define(:title, :summary) do
    def to_s = [title, summary].compact_blank.join(" — ")
  end

  MAX_REDIRECTS = 5
  USER_AGENT = "everything_app feed reader"

  attr_reader :source

  def initialize(source)
    @source = source.to_s
    @url = URI(FEEDS.fetch(@source) { raise Error, "unknown news source #{@source.inspect}" })
  end

  # Today's snapshot for this source, fetching and saving it on first request.
  def snapshot
    today = Date.current
    NewsSnapshot.find_by(source: source, fetched_on: today) || create_snapshot(today)
  end

  def text
    snapshot.text
  end

  def self.parse(xml)
    doc = Nokogiri::XML(xml)
    doc.remove_namespaces!

    doc.xpath("//item | //entry").filter_map do |node|
      title = plain_text(node.at_xpath("title"))
      summary = plain_text(node.at_xpath("description | summary | content"))
      next if title.blank? && summary.blank?

      Item.new(title: title.presence, summary: summary.presence)
    end
  end

  # Feed fields often carry escaped HTML; render it down to its visible text.
  def self.plain_text(node)
    return "" if node.nil?

    Nokogiri::HTML.fragment(node.text).text.squish
  end

  private

  def create_snapshot(date)
    items = self.class.parse(fetch_body)
    raise Error, "#{source} feed returned no items" if items.empty?

    NewsSnapshot.create!(
      source: source,
      feed_url: @url.to_s,
      fetched_on: date,
      items_count: items.size,
      text: items.map(&:to_s).join("\n")
    )
  rescue ActiveRecord::RecordNotUnique
    # Another process created today's snapshot while we were fetching.
    NewsSnapshot.find_by!(source: source, fetched_on: date)
  end

  def fetch_body(uri = @url, redirects_left = MAX_REDIRECTS)
    response = get(uri)

    case response
    when Net::HTTPSuccess
      response.body.to_s
    when Net::HTTPRedirection
      raise Error, "too many redirects fetching #{@url}" if redirects_left.zero?

      fetch_body(URI.join(uri.to_s, response["location"]), redirects_left - 1)
    else
      raise Error, "GET #{uri} failed (#{response.code})"
    end
  end

  def get(uri)
    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = USER_AGENT
    request["Accept"] = "application/rss+xml, application/atom+xml, application/xml, text/xml"

    Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: 20) do |http|
      http.request(request)
    end
  rescue SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError => e
    raise Error, "GET #{uri} failed: #{e.class}: #{e.message}"
  end
end
