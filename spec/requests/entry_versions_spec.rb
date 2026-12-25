require "rails_helper"

RSpec.describe "Entry versions", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }
  let(:entry) { account.writing_entries.create!(title: "My Piece", content: "First words") }

  before { sign_in account }

  def update_entry(content, **extra)
    patch writing_entry_path(entry), params: { writing_entry: { title: "My Piece", content: content }, **extra }
  end

  it "moves from never checked in, to matching, to changed" do
    expect(entry.version_state).to eq("never")

    entry.check_in!
    expect(entry.version_state).to eq("matches")

    entry.update!(content: "Second words")
    expect(entry.version_state).to eq("changed")
  end

  it "saves the editor's text and checks it in" do
    update_entry("Second words", check_in: "1", version_note: "Reworded")

    version = entry.reload.latest_version
    expect(version.number).to eq(1)
    expect(version.note).to eq("Reworded")
    expect(version.content.to_plain_text).to eq("Second words")
  end

  it "saves without checking in" do
    update_entry("Second words")

    expect(entry.reload.versions).to be_empty
  end

  it "does not add a version when nothing changed" do
    entry.check_in!

    post writing_entry_versions_path(entry)

    expect(entry.versions.count).to eq(1)
  end

  it "keeps older versions as they were" do
    entry.check_in!
    update_entry("Second words", check_in: "1")

    get writing_entry_version_path(entry, 1)

    expect(response.body).to include("First words")
    expect(response.body).not_to include("Second words")
    expect(entry.versions.count).to eq(2)
    expect { entry.versions.first.update!(title: "Changed") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it "shows the latest version by default when there are unchecked changes" do
    entry.check_in!
    entry.update!(content: "Second words")

    get writing_entry_path(entry)
    expect(response.body).to include("First words")
    expect(response.body).not_to include("Second words")

    get writing_entry_path(entry, current: 1)
    expect(response.body).to include("Second words")
  end

  it "removes versions with their entry" do
    entry.check_in!

    expect { entry.destroy! }.to change(EntryVersion, :count).by(-1)
  end

  context "with another account's entry" do
    let(:other) do
      owner = Account.create!(email: "someone-else@example.com", password: "password123456", confirmed_at: Time.current)
      owner.writing_entries.create!(title: "Not Yours", content: "...").tap(&:check_in!)
    end

    it "does not show its versions" do
      get writing_entry_version_path(other, 1)

      expect(response).to have_http_status(:not_found)
    end

    it "does not check it in" do
      post writing_entry_versions_path(other)

      expect(response).to have_http_status(:not_found)
    end
  end
end
