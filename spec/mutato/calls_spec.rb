# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe Mutato::Calls do
  subject(:calls) { described_class.new(Mutato::Generator.read(path).subjects) }

  let(:path) { File.join(File.realpath(Scratch.dir), "endless.rb") }
  let(:source) { <<~RUBY }
    class Endless
      def one = 1
      def two =
        2
      def ordinary
        3
      end
    end
  RUBY

  before { File.write(path, source) }

  # The file loaded afresh, into a module of its own, so that nothing is redefined.
  def endless
    space = Module.new
    load(path, space)
    space::Endless.new
  end

  def key(line)
    described_class.key(path, line)
  end

  {
    "a method on one line by it" => [:one, [2]],
    "a method on two lines by the first" => [:two, [3]],
    "no method whose body has line events" => [:ordinary, []]
  }.each do |what, (name, lines)|
    it "names #{what}" do
      calls.traced { endless.public_send(name) }
      expect(calls.take).to eq(lines.map { |line| key(line) })
    end
  end

  it "starts over once taken" do
    calls.traced { endless.one }
    calls.take
    expect(calls.take).to be_empty
  end

  it "follows a file loaded again" do
    calls.traced { [endless.one, endless.two] }
    expect(calls.take).to contain_exactly(key(2), key(3))
  end

  it "counts a call on another thread" do
    calls.traced do
      thread = Thread.new { endless.one }
      thread.join
    end
    expect(calls.take).to contain_exactly(key(2))
  end

  it "leaves out an eval that borrows the file's name" do
    space = Module.new
    calls.traced { space.class_eval(source, path) }
    space::Endless.new.one
    expect(calls.take).to be_empty
  end

  it "counts nothing once done" do
    loaded = calls.traced { endless }
    loaded.one
    expect(calls.take).to be_empty
  end

  it "follows no file once done" do
    calls.traced { nil }
    endless.one
    expect(calls.take).to be_empty
  end

  # Ruby reports no lines from inside a trace, so mutato needs these two to see `follow` run.
  describe "#follow" do
    let(:script) { RubyVM::InstructionSequence.compile_file(path) }

    def follow(eval_script)
      calls.follow(instance_double(TracePoint, instruction_sequence: script, eval_script:))
      stub_const("Endless", Class.new)
      script.eval
      Endless.new.one
      calls.take
    end

    it("traces a file") { expect(follow(nil)).to contain_exactly(key(2)) }
    it("does not trace an eval") { expect(follow("1")).to be_empty }
  end
end
