class RemoveStatusFromCommentThreads < ActiveRecord::Migration[8.1]
  def change
    remove_column :comment_threads, :status, :string, null: false, default: "open"
  end
end
