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
