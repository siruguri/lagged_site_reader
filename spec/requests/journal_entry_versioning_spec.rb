require "rails_helper"

RSpec.describe "Journal entries have no versions or comments", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }
  let(:entry) { account.writing_entries.create!(title: "Dear Diary", content: "First words", kind: :journal_entry) }

  before { sign_in account }

  it "shows the current text without version or comment controls, even if versions were checked in before" do
    entry.check_in!
    entry.update!(content: "Second words")

    get writing_entry_path(entry)
    expect(response.body).to include("Second words")
    expect(response.parsed_body.css(".version-history, .check-in, .unchecked-banner, .version-hint, .comment-layout")).to be_empty

    get edit_writing_entry_path(entry)
    expect(response.parsed_body.css(".version-history, .check-in")).to be_empty
  end

  it "does not check in, even when asked" do
    patch writing_entry_path(entry), params: { writing_entry: { title: "Dear Diary", content: "More" }, check_in: "1" }
    expect(entry.reload.versions).to be_empty

    post writing_entry_versions_path(entry)
    expect(response).to have_http_status(:not_found)
    expect(entry.versions).to be_empty
  end

  it "takes no comments" do
    entry.check_in!
    anchor = { quote: "First", prefix: "", suffix: " words", start_offset: 0 }

    post writing_entry_comment_threads_path(entry), params: { version_number: 1, anchor: anchor, body: "Hm" }

    expect(response).to have_http_status(:not_found)
    expect(CommentThread.count).to eq(0)
  end
end
