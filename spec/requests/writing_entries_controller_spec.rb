require "rails_helper"

RSpec.describe "WritingEntriesController#toggle_status", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }

  def json
    JSON.parse(response.body)
  end

  context "when signed in" do
    before { sign_in account }

    it "flips a draft writing_entry to published" do
      writing_entry = account.writing_entries.create!(title: "Draft Piece", content: "...", status: :draft)

      patch toggle_status_writing_entry_path(writing_entry), headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:ok)
      expect(json).to eq("id" => writing_entry.id, "status" => "published")
      expect(writing_entry.reload).to be_published
    end

    it "flips a published writing_entry back to draft" do
      writing_entry = account.writing_entries.create!(title: "Live Piece", content: "...", status: :published)

      patch toggle_status_writing_entry_path(writing_entry), headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:ok)
      expect(json).to eq("id" => writing_entry.id, "status" => "draft")
      expect(writing_entry.reload).to be_draft
    end

    it "does not toggle another account's writing_entry" do
      other_account = Account.create!(email: "someone-else@example.com", password: "password123456", confirmed_at: Time.current)
      other_writing_entry = other_account.writing_entries.create!(title: "Not Yours", content: "...", status: :draft)

      patch toggle_status_writing_entry_path(other_writing_entry), headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:not_found)
      expect(other_writing_entry.reload).to be_draft
    end
  end

  context "when signed out" do
    it "does not toggle the writing_entry" do
      writing_entry = account.writing_entries.create!(title: "Draft Piece", content: "...", status: :draft)

      patch toggle_status_writing_entry_path(writing_entry), headers: { "Accept" => "application/json" }

      expect(response).to have_http_status(:unauthorized)
      expect(writing_entry.reload).to be_draft
    end
  end
end

RSpec.describe "WritingEntriesController#show", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }

  before { sign_in account }

  it "shows your own writing_entry" do
    writing_entry = account.writing_entries.create!(title: "My Piece", content: "...")

    get writing_entry_path(writing_entry)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("My Piece")
  end

  it "does not show another account's writing_entry" do
    other_account = Account.create!(email: "someone-else@example.com", password: "password123456", confirmed_at: Time.current)
    other_writing_entry = other_account.writing_entries.create!(title: "Not Yours", content: "...")

    get writing_entry_path(other_writing_entry)

    expect(response).to have_http_status(:not_found)
  end
end

RSpec.describe "WritingEntriesController#create", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }

  before { sign_in account }

  it "creates a writing_practice entry by default" do
    post writing_entries_path, params: { writing_entry: { title: "New Piece", content: "..." } }

    expect(response).to redirect_to(writing_entries_path)
    expect(account.writing_entries.last).to be_writing_practice
  end

  it "creates a journal entry and returns to the Journal tab" do
    post writing_entries_path, params: { writing_entry: { title: "Dear Diary", content: "...", kind: "journal_entry" } }

    expect(response).to redirect_to(writing_entries_path(tab: "journal_entry"))
    expect(account.writing_entries.last).to be_journal_entry
  end
end

RSpec.describe "WritingEntriesController#index", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }

  before { sign_in account }

  def panel_titles(kind)
    Nokogiri::HTML(response.body).css("#panel-#{kind} .writing-entry-title").map { |link| link.text.strip }
  end

  it "shows the 5 most recent entries of each kind in its own tab" do
    6.times do |i|
      account.writing_entries.create!(title: "Practice #{i}", content: "...", created_at: (10 - i).days.ago)
    end
    account.writing_entries.create!(title: "Dear Diary", content: "...", kind: :journal_entry)

    get writing_entries_path

    expect(panel_titles("writing_practice")).to eq((1..5).map { |i| "Practice #{i}" }.reverse)
    expect(panel_titles("journal_entry")).to eq(["Dear Diary"])
    expect(response.body).to include("See all 6")
  end

  it "summarizes only the entries in each tab" do
    account.writing_entries.create!(title: "Short Practice", content: "one")
    account.writing_entries.create!(title: "Long Diary", content: "one two three", kind: :journal_entry)

    get writing_entries_path

    page = Nokogiri::HTML(response.body)
    expect(page.css("#panel-writing_practice .writing-entries-summary").text).to include("Short Practice")
    expect(page.css("#panel-writing_practice .writing-entries-summary").text).not_to include("Long Diary")
    expect(page.css("#panel-journal_entry .writing-entries-summary").text).to include("Long Diary")
  end

  it "lists every entry of one kind when asked" do
    6.times { |i| account.writing_entries.create!(title: "Practice #{i}", content: "...") }
    account.writing_entries.create!(title: "Dear Diary", content: "...", kind: :journal_entry)

    get writing_entries_path(kind: "writing_practice")

    titles = Nokogiri::HTML(response.body).css(".writing-entry-title").map { |link| link.text.strip }
    expect(titles).to match_array((0..5).map { |i| "Practice #{i}" })
  end
end

RSpec.describe "WritingEntriesController#edit and #update", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }
  let(:writing_entry) { account.writing_entries.create!(title: "My Piece", content: "Old words", typing_duration_seconds: 90) }

  before { sign_in account }

  it "shows the form with the saved writing time" do
    get edit_writing_entry_path(writing_entry)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("My Piece", "Old words", 'data-initial-seconds="90"')
  end

  it "saves changes and returns to the entry" do
    patch writing_entry_path(writing_entry), params: { writing_entry: { title: "Better Piece", content: "New words" } }

    expect(response).to redirect_to(writing_entry_path(writing_entry))
    expect(writing_entry.reload.title).to eq("Better Piece")
    expect(writing_entry.content.to_plain_text).to eq("New words")
  end

  it "re-renders the form when the title is blank" do
    patch writing_entry_path(writing_entry), params: { writing_entry: { title: "" } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(writing_entry.reload.title).to eq("My Piece")
  end

  let(:other) do
    other_account = Account.create!(email: "someone-else@example.com", password: "password123456", confirmed_at: Time.current)
    other_account.writing_entries.create!(title: "Not Yours", content: "...")
  end

  it "does not show the edit form for another account's entry" do
    get edit_writing_entry_path(other)

    expect(response).to have_http_status(:not_found)
  end

  it "does not update another account's entry" do
    patch writing_entry_path(other), params: { writing_entry: { title: "Mine now" } }
    expect(response).to have_http_status(:not_found)
    expect(other.reload.title).to eq("Not Yours")
  end
end
