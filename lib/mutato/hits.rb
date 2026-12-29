# frozen_string_literal: true

module Mutato
  # What ran, as the line map names it: lines, and calls of endless methods.
  class Hits
    def self.lines(path, data)
      data.fetch(:lines).each_with_index.filter_map do |count, index|
        "#{path}:#{index + 1}" if count&.positive?
      end
    end

    attr_reader :calls

    def initialize(prefixes, calls)
      @prefixes = prefixes
      @calls = calls
    end

    # Coverage's counters for the files under the prefixes.
    def own(counters)
      counters.select { |path, _| path.start_with?(*@prefixes) }
    end

    # The lines of these counters, and the calls since the last time.
    def take(counters)
      counters.flat_map { |path, data| Hits.lines(path, data) } + calls.take
    end
  end
end
