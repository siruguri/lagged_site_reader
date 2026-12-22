require "rails_helper"

RSpec.describe OpenaiClient do
  describe "initialization" do
    it "raises an error when API key is missing" do
      allow(Rails.application.credentials).to receive(:openai_api_key).and_return(nil)

      expect { described_class.new }.to raise_error(OpenaiClient::Error, /missing OpenAI API key/)
    end
  end

  describe "#ask" do
    subject(:client) { described_class.new }

    it "returns a string response" do
      response_body = {
        "choices" => [{ "message" => { "content" => "test answer" } }]
      }.to_json
      stub_http_request(body: response_body)

      result = client.ask(prompt: 'What is 2+2?')
      expect(result).to eq("test answer")
    end

    def sent_body(client)
      request_body = nil
      allow(Net::HTTP::Post).to receive(:new).and_wrap_original do |method, *args|
        post = method.call(*args)
        allow(post).to receive(:body=) { |body| request_body = body }
        post
      end
      stub_http_request(body: '{"choices": [{"message": {"content": "answer"}}]}')

      client.ask(prompt: 'prompt')
      JSON.parse(request_body)
    end

    it "sends max_completion_tokens and reasoning_effort, not max_tokens" do
      parsed = sent_body(client)

      expect(parsed["max_completion_tokens"]).to eq(OpenaiClient::MAX_COMPLETION_TOKENS)
      expect(parsed["reasoning_effort"]).to eq("low")
      expect(parsed).not_to have_key("max_tokens")
    end

    it "omits reasoning_effort when it is nil" do
      parsed = sent_body(described_class.new(model: "gpt-4.1-mini", reasoning_effort: nil))

      expect(parsed).not_to have_key("reasoning_effort")
    end

    it "raises when the token budget runs out before any answer" do
      stub_http_request(body: '{"choices": [{"message": {"content": ""}, "finish_reason": "length"}]}')

      expect { client.ask(prompt: 'prompt') }.to raise_error(OpenaiClient::Error, /max_completion_tokens/)
    end

    it "raises an error when the API response is not successful" do
      http_response = instance_double(Net::HTTPClientError, body: '{"error":{"message":"Invalid"}}', code: "401")
      allow(http_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)

      http = instance_double(Net::HTTP)
      allow(Net::HTTP).to receive(:new).and_return(http)
      allow(http).to receive(:use_ssl=)
      allow(http).to receive(:open_timeout=)
      allow(http).to receive(:read_timeout=)
      allow(http).to receive(:request).and_return(http_response)

      expect { client.ask(prompt: 'prompt') }.to raise_error(OpenaiClient::Error)
    end
  end

  describe "#writing_prompt" do
    subject(:client) { described_class.new }

    def capture_request_body
      body = nil
      allow(Net::HTTP::Post).to receive(:new).and_wrap_original do |method, *args|
        post = method.call(*args)
        allow(post).to receive(:body=) { |b| body = b }
        post
      end
      stub_http_request
      yield
      JSON.parse(body).dig("messages", 1, "content")
    end

    it "embeds lines from today's news snapshot in the prompt" do
      fetcher = instance_double(NewsFeedFetcher, text: "Bridge Reopens — Crews worked overnight.")
      allow(NewsFeedFetcher).to receive(:new).and_return(fetcher)

      prompt = capture_request_body { client.writing_prompt }

      expect(prompt).to include(%("Bridge Reopens — Crews worked overnight."))
    end

    it "falls through to another source when one fails" do
      good = instance_double(NewsFeedFetcher, text: "Working Feed Headline")
      bad = instance_double(NewsFeedFetcher)
      allow(bad).to receive(:text).and_raise(NewsFeedFetcher::Error, "boom")
      allow(NewsFeedFetcher).to receive(:new).and_return(bad, good)

      prompt = capture_request_body { client.writing_prompt }

      expect(prompt).to include("Working Feed Headline")
    end

    it "raises when no source yields news" do
      bad = instance_double(NewsFeedFetcher)
      allow(bad).to receive(:text).and_raise(NewsFeedFetcher::Error, "boom")
      allow(NewsFeedFetcher).to receive(:new).and_return(bad)

      expect { client.writing_prompt }.to raise_error(OpenaiClient::Error, /no news text/)
    end

    it "asks for a list and returns one of its entries" do
      allow(NewsFeedFetcher).to receive(:new).and_return(instance_double(NewsFeedFetcher, text: "Headline"))
      stub_http_request(body: { choices: [{ message: { content: "1. First idea\n2. \"Second idea\"\n\n- Third idea" } }] }.to_json)

      expect(["First idea", "Second idea", "Third idea"]).to include(client.writing_prompt)
    end

    it "raises when the model returns no list entries" do
      allow(NewsFeedFetcher).to receive(:new).and_return(instance_double(NewsFeedFetcher, text: "Headline"))
      stub_http_request(body: { choices: [{ message: { content: "  \n" } }] }.to_json)

      expect { client.writing_prompt }.to raise_error(OpenaiClient::Error, /no writing prompt candidates/)
    end
  end

  describe ".parse_list" do
    it "strips numbering, bullets and quotes and drops blank lines" do
      text = "1. Alpha\n2) \"Beta gamma\"\n\n* Delta\n• Epsilon\nZeta"

      expect(described_class.parse_list(text)).to eq(["Alpha", "Beta gamma", "Delta", "Epsilon", "Zeta"])
    end
  end

  private

  def stub_http_request(body: '{"choices": [{"message": {"content": "mocked"}}]}')
    http_response = instance_double(Net::HTTPSuccess, body: body, code: "200")
    allow(http_response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)

    http = instance_double(Net::HTTP)
    allow(Net::HTTP).to receive(:new).and_return(http)
    allow(http).to receive(:use_ssl=)
    allow(http).to receive(:open_timeout=)
    allow(http).to receive(:read_timeout=)
    allow(http).to receive(:request).and_return(http_response)
  end
end
