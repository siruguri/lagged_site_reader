# Shared by the controllers that write comments.
module Commenting
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_account!
    before_action :set_writing_entry
  end

  private

  def set_writing_entry
    @writing_entry = WritingEntry.accessible_to(current_account).writing_practice.find(params[:writing_entry_id])
  end

  # The page may be out of date: a newer version can be checked in while it is open.
  def reject_old_version
    redirect_to writing_entry_path(@writing_entry), alert: "A newer version was checked in, so that change wasn't saved."
  end
end
