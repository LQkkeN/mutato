# frozen_string_literal: true

require_relative "../abort"
require_relative "hunk"
require_relative "name"

module Mutato
  class Diff
    # A unified diff read row by row. The counts of a hunk say where it ends: an added line may
    # itself look like a header.
    class Patch
      # Each shows a diff, also where nothing but a name, a mode or a binary file changed.
      HEADERS = /^(?:\+\+\+ |diff --git |diff -r \h{12} |Index: |Submodule )/
      private_constant :HEADERS

      # The lines added, by file. Bytes, since a diff may hold any encoding.
      def self.added(text)
        bytes = text.b
        refuse("no unified diff in it") unless bytes.strip.empty? || bytes.match?(HEADERS)
        new.read(bytes.each_line(chomp: true))
      end

      def self.refuse(reason)
        raise Abort.new("--diff: #{reason}", code: 1)
      end

      def initialize
        @name = nil
        @hunk = nil
        @headed = nil
        @number = 0
      end

      def read(rows)
        added = rows.filter_map { |row| take(row) }
        finish
        added.group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
      end

      private

      # The file and line the row adds, nothing if it adds none.
      def take(row)
        @number += 1
        return content(row) if @hunk&.claims?(row)

        @hunk = nil
        header(row)
        nil
      end

      def finish
        Patch.refuse("it ends inside a hunk") if @hunk&.open?
        Patch.refuse("it ends inside a file's header") if @headed
      end

      def content(row)
        line = @hunk.line
        @hunk = @hunk.after(row) || refuse("not part of its hunk")
        [@name, line] if row.start_with?("+")
      end

      # Any other row is passed over, as every tool writes its own between the hunks. Subversion
      # writes an empty one where only properties changed, and no hunk.
      def header(row)
        if row.start_with?("--- ") then file(nil)
        elsif row.start_with?("+++ ") then file(Name.read(row))
        elsif row.start_with?("@@") then hunk(row)
        elsif row.empty? then @headed = nil
        end
      end

      def file(name)
        @name = name
        @headed = true
      end

      def hunk(row)
        refuse("a hunk before any file") unless @name
        @hunk = Hunk.read(row) || refuse("not a hunk of a unified diff, but perhaps of a merge")
        @headed = nil
      end

      def refuse(reason)
        Patch.refuse("line #{@number}: #{reason}")
      end
    end
    private_constant :Patch
  end
end
