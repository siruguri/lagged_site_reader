class WritingEntriesController < ApplicationController
  RECENT_PER_TAB = 5

  before_action :authenticate_account!

  def show
    @writing_entry = current_account.writing_entries.find(params[:id])
    # With unchecked changes, show the latest version unless the current text is asked for.
    @latest_version = @writing_entry.latest_version if @writing_entry.versioned?
    @unchecked_changes = @latest_version && @writing_entry.version_state == "changed"
    @shown_version = @latest_version if @unchecked_changes && !params[:current]
    if @writing_entry.journal_entry?
      @previous_entry = @writing_entry.previous_entry
      @next_entry = @writing_entry.next_entry
    end
  end

  def index
    @writing_entries = current_account.writing_entries.with_rich_text_content.order(created_at: :desc).to_a
    by_kind = @writing_entries.group_by(&:kind)
    # ?kind= lists every entry of that kind; an unknown value falls back to the tabs.
    @all_kind = params[:kind] if WritingEntry.kinds.key?(params[:kind])
    @all_of_kind = by_kind.fetch(@all_kind, []) if @all_kind
    @count_by_kind = by_kind.transform_values(&:size)
    @active_kind = @all_kind || (WritingEntry.kinds.key?(params[:tab]) ? params[:tab] : "writing_practice")
    of_active_kind = by_kind.fetch(@active_kind, [])
    @recent = of_active_kind.first(RECENT_PER_TAB)
    @longest = of_active_kind.select { |e| e.typing_duration_seconds.to_i.positive? }.max_by(&:typing_duration_seconds)
    @most_words = of_active_kind.max_by(&:word_count)
  end

  def new
    @writing_entry = WritingEntry.new(kind: WritingEntry.kinds.key?(params[:kind]) ? params[:kind] : "writing_practice")
  end

  def edit
    @writing_entry = current_account.writing_entries.find(params[:id])
  end

  def update
    @writing_entry = current_account.writing_entries.find(params[:id])
    saved = @writing_entry.transaction do
      next false unless @writing_entry.update(writing_entry_params)

      @writing_entry.check_in!(note: params[:version_note]) if params[:check_in] && @writing_entry.versioned?
      true
    end

    if saved
      redirect_to writing_entry_path(@writing_entry), notice: 'Submission updated successfully.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def toggle_status
    @writing_entry = current_account.writing_entries.find(params[:id])
    @writing_entry.update!(status: @writing_entry.published? ? "draft" : "published")
    render json: { id: @writing_entry.id, status: @writing_entry.status }
  end

  def create
    @writing_entry = current_account.writing_entries.build(writing_entry_params)
    if @writing_entry.save
      tab = @writing_entry.kind unless @writing_entry.writing_practice?
      redirect_to writing_entries_path(tab: tab), notice: 'Submission created successfully.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def writing_entry_params
    params.require(:writing_entry).permit(:title, :content, :status, :visibility, :typing_duration_seconds, :kind, tags: [])
  end
end
