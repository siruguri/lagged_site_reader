class CommentThreadsController < ApplicationController
  include Commenting

  def create
    version = @writing_entry.versions.find_by!(number: params[:version_number])
    return reject_old_version unless version == @writing_entry.latest_version

    anchor = params.require(:anchor).permit(:quote, :prefix, :suffix, :start_offset).to_h
    CommentThread.start!(version: version, author: current_account, anchor: anchor, body: params[:body])
    redirect_to writing_entry_path(@writing_entry)
  end
end
