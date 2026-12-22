class WritingController < ApplicationController
  def prompt
    writing_prompt = WritingPrompt.find_by(prompt_on: Date.current)

    @answer = writing_prompt || get_prompt_from_llm

    respond_to do |format|
      format.html
      format.json { render json: { prompt: @answer.prompt } }
    end
  end

  private
  def get_prompt_from_llm
    answer = OpenaiClient.new.writing_prompt(temperature: 1.0)
    WritingPrompt.create(prompt: answer, prompt_on: Date.current)
  end
end
