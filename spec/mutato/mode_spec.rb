# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe Mutato::Mode do
  let(:outcomes) do
    %i[uncovered missed unjudged caught load-time unloaded timeout].map do |name|
      Records.outcome(name)
    end
  end

  { Mutato::Mode::Run => :mutations, Mutato::Mode::Control => :controls }.each do |mode, todo|
    it "has #{mode.name.split("::").last} try the selection's #{todo}" do
      expect(mode.todo(instance_double(Mutato::Selection, todo => [:all]))).to eq([:all])
    end
  end

  {
    missed: %i[missed unjudged],
    unreached: %i[uncovered load-time unloaded],
    survivors: %i[missed unjudged uncovered load-time unloaded],
    failed_controls: %i[unjudged caught timeout]
  }.each do |group, names|
    it "takes #{names.join(", ")} for #{group}, in that order" do
      found = described_class.public_send(group, outcomes)
      expect(found.map { |record| record.fetch(:outcome) }).to eq(names)
    end
  end

  it "takes a mutant some test ran as exercised" do
    expect(described_class).to be_exercised(Records.outcome(:missed))
  end

  it "takes a mutant no test ran as not exercised" do
    expect(described_class).not_to be_exercised(Records.outcome(:uncovered, examples: 0))
  end
end
