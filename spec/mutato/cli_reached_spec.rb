# frozen_string_literal: true

require_relative "../spec_helper"

# Code whose line events Ruby puts elsewhere, or leaves out.
RSpec.describe Mutato::CLI, :subprocess do
  endless = {
    "one on one line" => ["lib/endless.rb:6 replace `+` with `-`", "caught"],
    "one on two lines" => ["lib/endless.rb:9 replace `-` with `+`", "caught"],
    "one with a long header" => ["lib/endless.rb:14 replace `*` with `/`", "caught"],
    "a class method" => ["lib/endless.rb:16 replace `/` with `*`", "caught"],
    "a private one" => ["lib/endless.rb:18 replace `+` with `-`", "caught"],
    "a branch a test takes" => ["lib/endless.rb:23 replace `+` with `-`", "caught"],
    "a branch no test takes" => ["lib/endless.rb:25 replace `-` with `+`", "uncovered"],
    "a block in one" => ["lib/endless.rb:29 replace `+` with `-`", "caught"],
    "a block on its line" => ["lib/endless.rb:32 replace `-` with `+`", "caught"],
    "a heredoc in one" => ["lib/endless.rb:35 replace `*` with `/`", "caught"],
    "one no test calls" => ["lib/endless.rb:38 replace `+` with `-`", "uncovered"],
    "one only loading calls" => ["lib/endless.rb:40 replace `-` with `+`", "load-time"],
    "a block loading stored" => ["lib/endless.rb:43 replace `*` with `/`", "load-time"],
    "one in a file a test loads" => ["lib/late.rb:4 replace `+` with `-`", "caught"],
    "one no test calls in that file" => ["lib/late.rb:6 replace `-` with `+`", "uncovered"]
  }

  { "RSpec" => [], "Minitest" => %w[--test test] }.each do |framework, flags|
    describe "run on tested code with odd line events, by #{framework}" do
      let(:run) { FixtureRuns.run_in("reached", "run", "lib/reached.rb", *flags) }

      it "judges every mutant" do
        expect(run.labels_by_outcome.keys).to contain_exactly("caught", "missed"), run.stderr
      end
    end

    describe "run on endless methods, by #{framework}" do
      let(:run) do
        FixtureRuns.run_in("reached", "run", "lib/endless.rb", "lib/late.rb", *flags)
      end
      let(:outcomes) { run.outcome_by_place }

      endless.each do |what, (place, outcome)|
        it("finds #{what} #{outcome}") { expect(outcomes.fetch(place)).to eq(outcome) }
      end

      it("exits 2") { expect(run.status.exitstatus).to eq(2) }

      it "credits no test with a call a hook made" do
        hooked = [*flags, "--config", "hooked.mutato.rb", "--only", "2ecb71c000aa"]
        run = FixtureRuns.run_in("reached", "run", "lib/endless.rb", *hooked)
        expect(run.labels_by_outcome.keys).to eq(%w[uncovered]), run.stderr
      end

      it "passes its control" do
        control = FixtureRuns.run_in("reached", "control", "lib/endless.rb", *flags)
        expect(control.stderr).to include("control OK: 10 of 13"), control.stderr
      end
    end
  end
end
