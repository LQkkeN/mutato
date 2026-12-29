# frozen_string_literal: true

require_relative "../spec_helper"
require_relative "../support/edits"

RSpec.describe Mutato::Diff do
  around { |example| Dir.chdir(Scratch.dir, &example) }

  # The edits' lines the diff is wrong about.
  def misread(edits, text)
    diff = described_class.new(text)
    edits.lines.reject { |path, line, added| diff.touches?(path, line..line) == added }
  end

  # Of a broken diff, the lines it adds and the edit did not; none when it is refused.
  def invented(edits)
    misread(edits, edits.broken).reject(&:last)
  rescue Mutato::Abort
    []
  end

  (1..40).each do |seed|
    context "with the random edits of seed #{seed}" do
      let(:edits) { Edits.new(Random.new(seed)) }

      it "finds the lines git says were added, and no others" do
        expect(misread(edits, edits.diff)).to be_empty
      end

      it "refuses the diff broken, or finds no line in it that was not added" do
        found = Array.new(10) { invented(edits) }
        expect(found.flatten(1)).to be_empty
      end
    end
  end
end
