# Replies to an existing thread.
class CommentsController < ApplicationController
  include Commenting

  def create
    thread = @writing_entry.comment_threads.find(params[:comment_thread_id])
    return reject_old_version unless thread.writable?

    thread.comments.create!(account: current_account, body: params[:body])
    redirect_to writing_entry_path(@writing_entry)
  end
end
