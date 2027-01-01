# frozen_string_literal: true

require "open3"
require_relative "spec_helper"

RSpec.describe Mutato do
  describe "release notes" do
    let(:script) { File.expand_path("../.github/release-notes.awk", __dir__) }
    let(:changelog) { <<~MARKDOWN }
      # Changelog

      Notable changes.

      ## [Unreleased]

      ## [0.2.0] - 2026-10-05

      ### Added

      - It goes
        on and
        on.
      - Another.

      ### Fixed

      - A bug.

      ## [0.1.0] - 2026-10-03

      - The first.
    MARKDOWN

    {
      "0.2.0" => "### Added\n\n- It goes on and on.\n- Another.\n\n### Fixed\n\n- A bug.\n",
      "0.1.0" => "- The first.\n",
      "0.3.0" => ""
    }.each do |version, notes|
      it "are the section of #{version}, each entry on one line" do
        command = ["awk", "-v", "version=#{version}", "-f", script]
        printed, = Open3.capture2e(*command, stdin_data: changelog)
        expect(printed).to eq(notes)
      end
    end
  end
end
