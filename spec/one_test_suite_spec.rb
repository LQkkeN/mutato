# frozen_string_literal: true

require_relative "spec_helper"

RSpec.describe OneTestSuite do
  before { described_class.load_calc }

  it "passes on the calc fixture as it is" do
    expect(described_class.new.run([described_class::TEST]).status).to eq(0)
  end

  it "names its test when that fails" do
    suite = described_class.new(passes: -> { false })
    expect(suite.run([described_class::TEST]).failing).to eq(described_class::TEST)
  end
end
