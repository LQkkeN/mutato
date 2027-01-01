# frozen_string_literal: true

require_relative "spec_helper"

RSpec.describe OwnWarnings do
  let(:root) { File.expand_path("..", __dir__) }

  %w[lib/mutato.rb exe/mutato spec/spec_helper.rb].each do |path|
    it "raises on a warning from #{path}" do
      message = "#{root}/#{path}:1: warning: unused"
      expect { Warning.warn(message) }.to raise_error(RuntimeError, message)
    end
  end

  it "prints a warning from a gem" do
    message = "/gems/a.rb:1: warning: unused"
    expect { Warning.warn(message) }.to output(message).to_stderr
  end

  it "prints a warning from a fixture" do
    message = "#{root}/spec/fixtures/calc/lib/calc.rb:1: warning: unused"
    expect { Warning.warn(message) }.to output(message).to_stderr
  end
end
