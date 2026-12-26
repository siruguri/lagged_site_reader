require "rails_helper"

RSpec.describe "Comments", type: :request do
  let(:account) { Account.create!(email: "writer@example.com", password: "password123456", confirmed_at: Time.current) }
  let(:entry) { account.writing_entries.create!(title: "My Piece", content: "First words") }
  let(:version) { entry.check_in! && entry.latest_version }
  let(:anchor) { { quote: "First", prefix: "", suffix: " words", start_offset: 0 } }

  before { sign_in account }

  def start_thread(number: version.number, body: "Stronger verb?")
    post writing_entry_comment_threads_path(entry), params: { version_number: number, anchor: anchor, body: body }
  end

  def thread_on_version
    CommentThread.start!(version: version, author: account, anchor: anchor, body: "Stronger verb?")
  end

  def check_in_again
    entry.update!(content: "Second words")
    entry.check_in!
  end

  it "starts a thread on the latest version" do
    start_thread

    thread = entry.comment_threads.sole
    expect(thread).to be_open
    expect(thread.anchors.sole).to have_attributes(entry_version: version, quote: "First", suffix: " words")
    expect(thread.comments.sole.body).to eq("Stronger verb?")

    get writing_entry_path(entry)
    expect(response.body).to include("Stronger verb?")
    # The composer stays out of sight until a selection is being commented on.
    expect(response.parsed_body.at_css("form.comment-composer[hidden]")).to be_present
  end

  it "saves nothing for a blank comment" do
    start_thread(body: " ")

    expect(response).to have_http_status(:unprocessable_entity)
    expect([ CommentThread.count, CommentAnchor.count, Comment.count ]).to eq([ 0, 0, 0 ])
  end

  it "replies, resolves and reopens" do
    thread = thread_on_version

    post writing_entry_comment_thread_comments_path(entry, thread), params: { body: "Changed it" }
    patch writing_entry_comment_thread_path(entry, thread), params: { status: "resolved" }

    expect(thread.comments.count).to eq(2)
    expect(thread.reload).to be_resolved

    patch writing_entry_comment_thread_path(entry, thread), params: { status: "open" }
    expect(thread.reload).to be_open
  end

  it "keeps threads on older versions read only" do
    thread = thread_on_version
    check_in_again

    start_thread(number: 1)
    post writing_entry_comment_thread_comments_path(entry, thread), params: { body: "Late reply" }
    patch writing_entry_comment_thread_path(entry, thread), params: { status: "resolved" }

    expect(CommentThread.count).to eq(1)
    expect(thread.comments.count).to eq(1)
    expect(thread.reload).to be_open

    get writing_entry_version_path(entry, 1)
    expect(response.body).to include("Stronger verb?")
    expect(response.body).not_to include("comment-composer", "comment-form")

    get writing_entry_path(entry)
    expect(response.body).not_to include("Stronger verb?")
  end

  it "offers no commenting on an uncommitted draft" do
    thread_on_version
    entry.update!(content: "Second words")

    get writing_entry_path(entry)
    expect(response.body).to include("Stronger verb?", "comment-composer")

    get writing_entry_path(entry, current: 1)
    expect(response.body).not_to include("Stronger verb?", "comment-composer")
  end

  it "offers no commenting before the first check-in" do
    get writing_entry_path(entry)

    expect(response.body).to include("Check in to get comments.")
    expect(response.body).not_to include("comment-composer")
  end

  it "removes threads with their entry" do
    thread_on_version

    entry.destroy!

    expect([ CommentThread.count, CommentAnchor.count, Comment.count ]).to eq([ 0, 0, 0 ])
  end

  it "does not allow comments on an entry the account can't get to" do
    thread = thread_on_version
    stranger = Account.create!(email: "someone-else@example.com", password: "password123456", confirmed_at: Time.current)

    # Signed in before each request: a request that 404s doesn't keep the session.
    sign_in stranger
    start_thread
    expect(response).to have_http_status(:not_found)

    sign_in stranger
    post writing_entry_comment_thread_comments_path(entry, thread), params: { body: "Hello" }
    expect(response).to have_http_status(:not_found)

    sign_in stranger
    patch writing_entry_comment_thread_path(entry, thread), params: { status: "resolved" }
    expect(response).to have_http_status(:not_found)
  end
end
