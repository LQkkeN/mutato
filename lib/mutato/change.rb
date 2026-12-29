# frozen_string_literal: true

module Mutato
  # `shown` is where the mutant is reported; offset and bytes are what it replaces.
  Change = Data.define(:genre, :node, :shown, :offset, :bytes, :replacement, :description) do
    def self.whole(node, replacement, description)
      location = node.location
      new(
        genre: nil,
        node:,
        shown: location,
        offset: location.start_offset,
        bytes: location.length,
        replacement:,
        description:
      )
    end

    def at(location)
      with(shown: location, offset: location.start_offset, bytes: location.length)
    end

    def covering(extent)
      offset, bytes = extent
      with(offset:, bytes:)
    end

    def original(source)
      source.byteslice(offset, bytes)
    end

    # Coverage marks one line of a statement: the others go by it.
    def where(cursor)
      span = Extent.lines(cursor.statement || node)
      {
        line: shown.start_line,
        col: shown.start_column + 1,
        start_line: span.begin,
        end_line: span.end,
        outer_lines: cursor.outer_lines(node)
      }
    end

    def what(source)
      { genre:, offset:, bytes:, original: original(source), replacement:, description: }
    end
  end
  public_constant :Change
end
