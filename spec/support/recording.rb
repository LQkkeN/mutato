# frozen_string_literal: true

require_relative "../../lib/mutato"
require_relative "../../lib/mutato/cli"
require_relative "fixture_runs"

# What mutato makes of the calc fixture: its every mutant, with the lines whose tests judge it,
# then the summary. The specs compare it with the one recorded, which `rake record` writes.
module Recording
  PATH = FixtureRuns.path("mutants.txt")
  public_constant :PATH

  module_function

  def listing
    FixtureRuns.within { lines(Mutato::Selection.new(%w[lib], Mutato::Options.parse([]))) }
      .map { |line| "#{line}\n" }
      .join
  end

  def lines(selection)
    mutations = selection.mutations
    mutations.map { |mutation| line(mutation) } + selection.summary(mutations)
  end

  def line(mutation)
    outer = mutation.outer_lines
    blocks = mutation.subject.block_lines
    via = " via #{outer.begin}-#{outer.end}" if outer
    span = "lines #{mutation.start_line}-#{mutation.end_line}#{via}"
    "#{mutation.listing}  #{span}#{" blocks #{blocks.join(",")}" if blocks.any?}"
  end
end
