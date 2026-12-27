require "rails_helper"

RSpec.describe "Writing entry tags", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }
  let(:entry) { account.writing_entries.create!(title: "My Piece", content: "First words", tags: ["lake"]) }

  before { sign_in account }

  def update_tags(tags)
    patch writing_entry_path(entry), params: { writing_entry: { title: "My Piece", content: "First words", tags: tags } }
  end

  it "saves tags in lower case, without duplicates or ones that are too short or malformed" do
    update_tags(["", "Lake", "lake", "calm_day", "a-1", "#1", "ab", "two words"])

    expect(entry.reload.tags).to eq(["lake", "calm_day", "a-1"])
  end

  it "saves the removal of the last tag" do
    update_tags([""])

    expect(entry.reload.tags).to eq([])
  end

  it "saves tags on a new entry" do
    post writing_entries_path, params: { writing_entry: { title: "New", content: "Words", tags: ["", "calm"] } }

    expect(account.writing_entries.last.tags).to eq(["calm"])
  end

  it "hands the editor the account's own tags, most used first" do
    entry
    account.writing_entries.create!(title: "Two", content: "Words", tags: ["calm", "rain"])
    account.writing_entries.create!(title: "Three", content: "Words", tags: ["rain"])
    other = Account.create!(email: "other@example.com", password: "password123456", confirmed_at: Time.current)
    other.writing_entries.create!(title: "Theirs", content: "Words", tags: ["secret"])

    get new_writing_entry_path

    library = Nokogiri::HTML(response.body).at_css(".tag-box")["data-library"]
    expect(JSON.parse(library)).to eq([["rain", 2], ["calm", 1], ["lake", 1]])
  end

  it "lists tags on the entry page and hands them to the editor" do
    get writing_entry_path(entry)
    expect(response.body).to include("#lake")

    get edit_writing_entry_path(entry)
    expect(response.body).to include('value="lake"')
  end
end
