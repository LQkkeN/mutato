# frozen_string_literal: true

module Mutato
  # The calls of endless methods: Ruby gives their bodies no line event of their own.
  class Calls
    def self.key(path, line)
      "#{path}:#{line}:call"
    end

    def initialize(subjects)
      endless = subjects.select(&:endless?).group_by { |subject| File.expand_path(subject.file) }
      @lines = endless.transform_values { |group| group.map(&:line) }
      @called = @lines.transform_values { Set.new }
      @tracers = []
    end

    # Files are followed from when they compile, so one loaded late or again counts too.
    def traced
      trace(:script_compiled) { |event| follow(event) }
      yield
    ensure
      @tracers.each(&:disable)
    end

    # An eval may borrow a file's name.
    def follow(compiled)
      script = compiled.instruction_sequence
      called = @called[script.path] unless compiled.eval_script
      trace(:call, target: script) { |event| called << event.lineno } if called
    end

    # The keys of the methods called since the last time, by def line.
    def take
      keys = @called.flat_map { |path, called| keys_of(path, called) }
      @called.each_value(&:clear)
      keys
    end

    private

    def keys_of(path, called)
      lines = @lines.fetch(path) & called.to_a
      lines.map { |line| Calls.key(path, line) }
    end

    def trace(event, **target, &)
      tracer = TracePoint.new(event, &)
      tracer.enable(**target)
      @tracers << tracer
    end
  end
end
