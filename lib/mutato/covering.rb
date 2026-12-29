# frozen_string_literal: true

module Mutato
  class Covering
    def initialize(mutation, baseline)
      @mutation = mutation
      @baseline = baseline
    end

    def ids
      ids = stored? ? [] : @baseline.covering(@mutation.line_keys(lines))
      @baseline.prioritize(ids, @mutation.file)
    end

    def absence
      return :unloaded unless @baseline.loaded?(File.expand_path(@mutation.file))

      booted = @baseline.booted?(@mutation.line_keys(stored? ? holding : lines))
      booted ? :"load-time" : :uncovered
    end

    private

    # Blocks run later than their method: outside one, skip its lines; inside, use its statement.
    def lines
      span = @mutation.span.to_a
      @mutation.outer_lines ? span : span - @mutation.subject.block_lines
    end

    # All its lines outside blocks: a multi-line literal's line event is on its first element.
    def holding
      @mutation.outer_lines.to_a - @mutation.subject.block_lines
    end

    def stored?
      @mutation.outer_lines && @baseline.covering(@mutation.line_keys(holding)).empty?
    end
  end
end
