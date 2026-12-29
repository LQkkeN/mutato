# frozen_string_literal: true

module Mutato
  class Visitor
    # Inside a block, `outer` stays the statement outside it, whose tests judge the mutant.
    # Inside a ternary, both stay: before Ruby 3.4 its arms get no line event of their own.
    Cursor = Data.define(:statement, :outer, :in_block, :in_ternary) do
      def self.start
        new(statement: nil, outer: nil, in_block: false, in_ternary: false)
      end

      def at(statement)
        return self if in_ternary

        with(statement:, outer: in_block ? outer : statement)
      end

      def inside_block
        with(in_block: true, in_ternary: false)
      end

      def inside_ternary
        with(in_ternary: true)
      end

      def outer_lines(node)
        return unless in_block

        Extent.lines(outer || node)
      end
    end
    private_constant :Cursor
  end
end
