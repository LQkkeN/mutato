# frozen_string_literal: true

module Mutato
  class Diff
    # What is left of a hunk: lines of the old file, lines of the new one, and where that one is.
    class Hunk
      HEADER = /\A@@ -\d+(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/
      # How many lines of each file a row is, by its first character. An empty row is context.
      ROWS = { "+" => [0, 1], "-" => [1, 0], " " => [1, 1], "" => [1, 1], "\\" => [0, 0] }.freeze
      private_constant :HEADER, :ROWS

      # A count left out is one line.
      def self.read(row)
        found = row.match(HEADER)
        return unless found

        old, line, new = found.captures.map { |number| Integer(number || "1", 10) }
        new([old, new], line)
      end

      attr_reader :line

      def initialize(left, line)
        @left = left
        @line = line
      end

      def open?
        @left.any?(&:positive?)
      end

      # An added line right after the last is one that the counts leave out.
      def claims?(row)
        open? || row.match?(/\A\+(?!\+\+ )/)
      end

      # What is left after the row, nothing if it is not part of the hunk.
      def after(row)
        counts = ROWS[row[0, 1]]
        return unless counts

        left = @left.zip(counts).map { |rows, taken| rows - taken }
        Hunk.new(left, @line + counts.last) if left.none?(&:negative?)
      end
    end
    private_constant :Hunk
  end
end
