# frozen_string_literal: true

require_relative "tally"

module Mutato
  class CoverageListener
    EVENTS = %i[example_group_started example_started example_finished].freeze
    public_constant :EVENTS

    attr_reader :tally

    def initialize(hits)
      @tally = Tally.fresh(hits)
      @hooks = GroupHooks.new
      @started = Clock.now
    end

    def example_group_started(_notification)
      @hooks.credit_suite(@tally.line_map) { @tally.read }
      @hooks.expect_hooks
    end

    def example_started(notification)
      @started = Clock.now
      @hooks.credit(notification.example.example_group, @tally.line_map) { @tally.read }
    end

    def example_finished(notification)
      example = notification.example
      id = example.id
      @tally.finish(id, Clock.since(@started), @tally.read)
      @tally.failed << id if example.execution_result.status == :failed
    end
  end
end
