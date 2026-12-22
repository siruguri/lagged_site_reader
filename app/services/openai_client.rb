# frozen_string_literal: true

require "net/http"

# Thin client for short question/answer calls to the OpenAI Chat Completions
# API. Answer length is kept short by the system instruction. For reasoning
# models, max_completion_tokens also covers hidden reasoning tokens, so it's a
# runaway guard rather than an answer-length cap.
class OpenaiClient
  class Error < StandardError; end

  API_URL = URI("https://api.openai.com/v1/chat/completions")
  SYSTEM_PROMPT = "Answer as briefly as possible. Avoid all conversational courtesies."
  NEWS_SNIPPET_ITEMS = 3
  PROMPT_CANDIDATES = 8
  MAX_COMPLETION_TOKENS = 4_000

  # reasoning_effort: nil omits the parameter, for non-reasoning models such as
  # gpt-4.1-mini. gpt-6.2-sol rejects "none" and "minimal"; "low" is its floor.
  def initialize(api_key: Rails.application.credentials.openai_api_key, model: "gpt-6.2-sol", reasoning_effort: "low")
    raise Error, "missing OpenAI API key" if api_key.blank?

    @api_key = api_key
    @model = model
    @reasoning_effort = reasoning_effort
  end

  # One writing prompt, picked at random from a list the model generates in a
  # single call. Asking for a list makes the model vary its phrasing across
  # entries, which a single-answer request doesn't.
  def writing_prompt(temperature: 1.0)
    writing_prompt_candidates(temperature: temperature).sample
  end

  def writing_prompt_candidates(temperature: 1.0, prompt: writing_prompt_query)
    candidates = self.class.parse_list(ask(temperature: temperature, prompt: prompt))
    raise Error, "model returned no writing prompt candidates" if candidates.empty?

    candidates
  end

  # Splits a model-written list into entries, dropping numbering, bullets and
  # wrapping quotes.
  def self.parse_list(text)
    text.to_s.lines.filter_map do |line|
      entry = line.strip.sub(/\A(?:\d+[.)]|[-*•])\s*/, "").delete_prefix('"').delete_suffix('"').strip
      entry.presence
    end
  end

  def ask(prompt:, temperature: 0.2)
    body = {
      model: @model,
      messages: [
        { role: "system", content: SYSTEM_PROMPT },
        { role: "user", content: prompt }
      ],
      max_completion_tokens: MAX_COMPLETION_TOKENS,
      temperature: temperature
    }
    body[:reasoning_effort] = @reasoning_effort if @reasoning_effort

    choice = post(body).dig("choices", 0)
    content = choice&.dig("message", "content").to_s.strip
    if content.empty? && choice&.dig("finish_reason") == "length"
      raise Error, "completion hit max_completion_tokens (#{MAX_COMPLETION_TOKENS}) before producing an answer"
    end

    content.presence
  end

  private

  def writing_prompt_query
    <<~PROMPT.squish
      Reading this text from today's news, "#{todays_news}", produce a list of #{PROMPT_CANDIDATES}
      short English phrases, each of which isn't a complete sentence and expresses
      some coherent idea or concept, inspired by one or more concepts in the news snippet. Each is meant to
      serve as a writing prompt. Make the phrases as different from one another as possible.
      Output only the list, one phrase per line, with no numbering.
    PROMPT
  end

  # A few random headline/summary lines from a random news source's snapshot
  # for today. Falls through to the next source if one can't be fetched.
  def todays_news
    NewsFeedFetcher::FEEDS.keys.shuffle.each do |source|
      lines = NewsFeedFetcher.new(source).text.lines(chomp: true)
      return lines.sample(NEWS_SNIPPET_ITEMS).join(" ")
    rescue NewsFeedFetcher::Error => e
      Rails.logger.warn "OpenaiClient: skipping news source #{source}: #{e.message}"
    end

    raise Error, "no news text available from any source"
  end

  def post(body)
    request = Net::HTTP::Post.new(API_URL)
    request["Authorization"] = "Bearer #{@api_key}"
    request["Content-Type"] = "application/json"
    request.body = body.to_json

    http = Net::HTTP.new(API_URL.host, API_URL.port)
    http.use_ssl = true
    http.open_timeout = 10
    http.read_timeout = 20

    response = http.request(request)
    parsed = JSON.parse(response.body)
    raise Error, parsed.dig("error", "message") || "OpenAI request failed (#{response.code})" unless response.is_a?(Net::HTTPSuccess)

    parsed
  end
end
