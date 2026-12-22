# frozen_string_literal: true

require "rails_helper"

RSpec.describe NewsFeedFetcher do
  describe "#snapshot" do
    let(:fetcher) { described_class.new("nyt_home") }
    let(:feed) { "<rss><channel><item><title>Fresh Headline</title></item></channel></rss>" }

    it "fetches and stores today's feed when no snapshot exists for today" do
      NewsSnapshot.create!(source: "nyt_home", feed_url: "x", fetched_on: Date.yesterday, text: "Old")
      allow(fetcher).to receive(:fetch_body).and_return(feed)

      snapshot = fetcher.snapshot

      expect(snapshot).to have_attributes(fetched_on: Date.current, text: "Fresh Headline", items_count: 1)
      expect(NewsSnapshot.count).to eq(2)
    end

    it "returns today's stored snapshot without fetching" do
      stored = NewsSnapshot.create!(source: "nyt_home", feed_url: "x", fetched_on: Date.current, text: "Stored")
      expect(fetcher).not_to receive(:fetch_body)

      expect(fetcher.snapshot).to eq(stored)
    end

    it "raises on an unknown source" do
      expect { described_class.new("nope") }.to raise_error(NewsFeedFetcher::Error, /unknown news source/)
    end
  end

  describe ".parse" do
    it "extracts titles and HTML-stripped descriptions from RSS" do
      xml = <<~XML
        <?xml version="1.0"?>
        <rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/">
          <channel>
            <title>Feed</title>
            <item>
              <title>Bridge Reopens After Storm</title>
              <description>&lt;p&gt;Crews worked &lt;b&gt;overnight&lt;/b&gt;.&lt;/p&gt;</description>
            </item>
            <item><title>Headline Only</title></item>
            <item><title> </title></item>
          </channel>
        </rss>
      XML

      items = described_class.parse(xml)

      expect(items.map(&:to_s)).to eq(["Bridge Reopens After Storm — Crews worked overnight.", "Headline Only"])
    end

    it "extracts entries from Atom" do
      xml = <<~XML
        <?xml version="1.0"?>
        <feed xmlns="http://www.w3.org/2005/Atom">
          <title>Feed</title>
          <entry><title>Atom Title</title><summary>Atom summary.</summary></entry>
        </feed>
      XML

      expect(described_class.parse(xml).map(&:to_s)).to eq(["Atom Title — Atom summary."])
    end
  end
end
