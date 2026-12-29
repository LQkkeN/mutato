# frozen_string_literal: true

module Mutato
  module Mode
    module Run
      module_function

      def todo(selection)
        selection.mutations
      end

      def exit_code(outcomes)
        Mode.survivors(outcomes).any? ? 2 : 0
      end

      def summary(outcomes)
        unreached = section("UNREACHED", Mode.unreached(outcomes)) do |outcome|
          "  (#{outcome.fetch(:outcome)})"
        end
        unreached + section("MISSED", Mode.missed(outcomes)) { |outcome| flaky_note(outcome) }
      end

      def section(title, outcomes)
        return [] if outcomes.empty?

        lines = outcomes.map do |outcome|
          "  #{outcome.fetch(:id)}  #{outcome.fetch(:label)}#{yield(outcome)}"
        end
        ["\n#{title}:", *lines]
      end

      def flaky_note(outcome)
        excluded = outcome.fetch(:flaky, [])
        "  (#{excluded.size} flaky tests excluded)" if excluded.any?
      end

      def annotate(outcomes, console, format)
        Annotations.new(console).show(outcomes, format)
      end
    end
  end
end
