# frozen_string_literal: true

module Utilities
  # Generates writing prompts through OpenaiClient without saving anything,
  # printing the query sent and every candidate returned, marking the pick (=>).
  # Meant for eyeballing prompt quality/variety, e.g.:
  #
  #   bin/rails runner 'Utilities::WritingPromptTrial.call'
  #   bin/rails runner 'Utilities::WritingPromptTrial.call(count: 10, temperature: 0.7)'
  class WritingPromptTrial
    def self.call(count: 5, temperature: 1.0, io: $stdout)
      new(count: count, temperature: temperature, io: io).call
    end

    def initialize(count:, temperature:, io:)
      @count = count
      @temperature = temperature
      @io = io
      @client = OpenaiClient.new
    end

    def call
      @io.puts "model=#{@client.instance_variable_get(:@model)} temperature=#{@temperature} count=#{@count}"

      Array.new(@count) do |i|
        query = @client.send(:writing_prompt_query)
        candidates = @client.writing_prompt_candidates(temperature: @temperature, prompt: query)
        pick = candidates.sample

        @io.puts "\n##{i + 1}"
        @io.puts "  query: #{query}"
        candidates.each { |c| @io.puts "  #{c == pick ? '=>' : '  '} #{c}" }
        pick
      end
    end
  end
end
