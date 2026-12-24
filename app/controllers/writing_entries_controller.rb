class WritingEntriesController < ApplicationController
  before_action :authenticate_account!

  def show
    @writing_entry = WritingEntry.find params[:id]
  end

  def index
    @writing_entries = current_account.writing_entries.with_rich_text_content.order(created_at: :desc).to_a
    @longest_writing = @writing_entries.select { |s| s.typing_duration_seconds.to_i.positive? }
                                       .max_by(&:typing_duration_seconds)
    @most_words = @writing_entries.max_by(&:word_count)
  end

  def new
    @writing_entry = WritingEntry.new
  end

  def toggle_status
    @writing_entry = current_account.writing_entries.find(params[:id])
    @writing_entry.update!(status: @writing_entry.published? ? "draft" : "published")
    render json: { id: @writing_entry.id, status: @writing_entry.status }
  end

  def create
    @writing_entry = current_account.writing_entries.build(writing_entry_params)
    if @writing_entry.save
      redirect_to writing_entries_path, notice: 'Submission created successfully.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def writing_entry_params
    params.require(:writing_entry).permit(:title, :content, :status, :visibility, :typing_duration_seconds)
  end
end
