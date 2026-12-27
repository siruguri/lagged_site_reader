class EntryVersionsController < ApplicationController
  before_action :authenticate_account!
  before_action :set_writing_entry

  def show
    @version = @writing_entry.versions.find_by!(number: params[:number])
  end

  # Checking in from the entry's page. The editor checks in through
  # WritingEntriesController#update, which saves the text first.
  def create
    @writing_entry.check_in!(note: params[:version_note])
    redirect_to writing_entry_path(@writing_entry)
  end

  private

  def set_writing_entry
    @writing_entry = current_account.writing_entries.writing_practice.find(params[:writing_entry_id])
  end
end
