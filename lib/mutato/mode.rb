# frozen_string_literal: true

require_relative "mode/control"
require_relative "mode/run"

module Mutato
  module Mode
    MISSED = %i[missed unjudged].freeze
    UNREACHED = %i[uncovered load-time unloaded].freeze
    PASSING_CONTROL = [:missed, *UNREACHED].freeze
    private_constant :MISSED, :UNREACHED, :PASSING_CONTROL

    module_function

    def missed(outcomes)
      outcomes.select { |outcome| MISSED.include?(outcome.fetch(:outcome)) }
    end

    def unreached?(outcome)
      UNREACHED.include?(outcome.fetch(:outcome))
    end

    def unreached(outcomes)
      outcomes.select { |outcome| unreached?(outcome) }
    end

    # What fails a run. The missed come first: GitHub shows only so many warnings.
    def survivors(outcomes)
      missed(outcomes) + unreached(outcomes)
    end

    def exercised?(outcome)
      outcome.fetch(:examples).positive?
    end

    def failed_controls(outcomes)
      outcomes.reject { |outcome| PASSING_CONTROL.include?(outcome.fetch(:outcome)) }
    end
  end
end
