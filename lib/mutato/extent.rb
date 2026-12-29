# frozen_string_literal: true

require "prism"

module Mutato
  # A node together with its heredocs, whose bodies lie below it.
  module Extent
    HEREDOC_CAPABLE = [
      Prism::StringNode,
      Prism::InterpolatedStringNode,
      Prism::XStringNode,
      Prism::InterpolatedXStringNode
    ].freeze
    private_constant :HEREDOC_CAPABLE

    module_function

    # Offset and length; the last terminator's newline stays.
    def bytes(node, source)
      location = node.location
      start = location.start_offset
      stop = [location.end_offset, *terminators(node).map(&:end_offset)].max
      stop -= 1 if source.getbyte(stop - 1) == "\n".ord
      [start, stop - start]
    end

    def lines(node)
      location = node.location
      location.start_line..[location.end_line, *terminators(node).map(&:start_line)].max
    end

    def terminators(node)
      heredocs = Nodes.each_node(node).select do |inner|
        Nodes.one_of?(inner, HEREDOC_CAPABLE) && inner.heredoc?
      end
      heredocs.map(&:closing_loc)
    end
  end
end
