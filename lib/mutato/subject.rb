# frozen_string_literal: true

module Mutato
  Subject = Data.define(:file, :name, :chain, :node, :singleton, :receiver, :skip, :block_lines) do
    # The constant that owns the method, `App::Calc`; empty at the top level.
    def owner_name
      receiver || chain.filter_map(&:last).join("::")
    end

    def qualified
      "#{owner_name}#{singleton ? "." : "#"}#{name}"
    end

    alias_method :to_s, :qualified

    def skipped_line
      "skipped #{qualified}: #{skip}  #{file}:#{line}"
    end

    def line
      node.location.start_line
    end

    # `def x = ...`
    def endless?
      !node.equal_loc.nil?
    end

    # The lines whose own events tell that the method ran them: an endless def's runs at load.
    def told_by_line(lines)
      lines.to_a - (endless? ? [line] : [])
    end

    # An endless body's first line has no event: the call tells.
    def told_by_call?(lines)
      endless? && lines.include?(node.body.location.start_line)
    end
  end
  public_constant :Subject
end
