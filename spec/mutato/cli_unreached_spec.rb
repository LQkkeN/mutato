# frozen_string_literal: true

require_relative "../spec_helper"

# Runs in which no test reaches the mutants, and nothing is missed.
RSpec.describe Mutato::CLI, :subprocess do
  shared_examples "a failed run" do |outcome|
    it("exits 2") { expect(run.status.exitstatus).to eq(2), run.stderr }
    it("finds them #{outcome}") { expect(run.labels_by_outcome.keys).to eq([outcome]) }
    it("lists them") { expect(run.stderr).to match(/^UNREACHED:\n  \h{12}  .*  \(#{outcome}\)$/) }
  end

  context "with a file the suite never loads" do
    let(:run) { FixtureRuns.run("run", "lib/more.rb", "--limit", "3") }

    it_behaves_like "a failed run", "unloaded"
  end

  context "with a method only loading runs" do
    let(:run) { FixtureRuns.run_in("reached", "run", "lib/endless.rb", "--only", "50b71098db08") }

    it_behaves_like "a failed run", "load-time"
  end

  context "when RSpec runs no example at all" do
    let(:env) { { "SPEC_OPTS" => "--dry-run" } }
    let(:run) { FixtureRuns.run("run", "lib", "--only", "968c86db16b7", env:) }

    it_behaves_like "a failed run", "uncovered"
  end
end
