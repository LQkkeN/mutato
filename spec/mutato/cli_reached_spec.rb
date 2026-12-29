# frozen_string_literal: true

require_relative "../spec_helper"

# Code whose line events Ruby puts elsewhere, or leaves out.
RSpec.describe Mutato::CLI, :subprocess do
  { "RSpec" => [], "Minitest" => %w[--test test] }.each do |framework, flags|
    describe "run on tested code with odd line events, by #{framework}" do
      let(:run) { FixtureRuns.run_in("reached", "run", "lib/reached.rb", *flags) }

      it "judges every mutant" do
        expect(run.labels_by_outcome.keys).to contain_exactly("caught", "missed"), run.stderr
      end
    end
  end
end
