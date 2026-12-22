class SubmissionsController < ApplicationController
  before_action :authenticate_account!

  def show
    @submission = Submission.find params[:id]
  end

  def index
    @submissions = current_account.submissions.with_rich_text_content.order(created_at: :desc).to_a
    @longest_writing = @submissions.select { |s| s.typing_duration_seconds.to_i.positive? }
                                   .max_by(&:typing_duration_seconds)
    @most_words = @submissions.max_by(&:word_count)
  end

  def new
    @submission = Submission.new
  end

  def toggle_status
    @submission = current_account.submissions.find(params[:id])
    @submission.update!(status: @submission.published? ? "draft" : "published")
    render json: { id: @submission.id, status: @submission.status }
  end

  def create
    @submission = current_account.submissions.build(submission_params)
    if @submission.save
      redirect_to submissions_path, notice: 'Submission created successfully.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def submission_params
    params.require(:submission).permit(:title, :content, :status, :visibility, :typing_duration_seconds)
  end
end
