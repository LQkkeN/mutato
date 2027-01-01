# frozen_string_literal: true

# An example that returns early, or loops over nothing, passes: every line of the specs has to run.
# The gate requires this file ahead of them.
require "coverage"
require "rspec/core"
require "rspec/matchers"

Coverage.start(lines: true)
RSpec.configure do |config|
  config.after(:suite) do
    # By a filter, or an `if:` of its own: its line counts as run, and RSpec counts the others.
    left = RSpec.world.all_examples - RSpec.world.filtered_examples.values.flatten
    raise "left out:\n#{left.map(&:location).join("\n")}" if left.any?

    # The fixtures are the specs' input, and only a subprocess loads coverage_first.
    subprocess_only = "#{__dir__}/support/coverage_first.rb"
    fixtures = Dir.glob("#{__dir__}/fixtures/**/*.rb", File::FNM_DOTMATCH)
    unmeasured = [__FILE__, subprocess_only, *fixtures]
    # The hidden ones too, which RSpec passes over.
    specs = Dir.glob("#{__dir__}/**/*.rb", File::FNM_DOTMATCH) - unmeasured
    files = Coverage.peek_result
    unloaded = specs - files.keys
    raise "never loaded:\n#{unloaded.join("\n")}" if unloaded.any?

    unrun = files.slice(*specs).flat_map do |path, runs|
      runs.fetch(:lines).each_with_index.filter_map { |ran, at| "#{path}:#{at + 1}" if ran == 0 }
    end
    raise "never ran in this process:\n#{unrun.join("\n")}" if unrun.any?
  end
end

# `all` passes on an empty list, and takes one line.
RSpec::Matchers::BuiltIn::All.prepend(
  Module.new do
    def matches?(actual)
      # Read once: a stream gives each line only the first time.
      items = actual.is_a?(Enumerable) ? actual.to_a : actual
      raise "`all` was given an empty list" if items == []

      super(items)
    end
  end
)
