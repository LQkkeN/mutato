# frozen_string_literal: true

module Mutato
  class Annotations
    FORMATS = { "github" => :github, "plain" => :plain }.freeze
    SUMMARY = <<~MARKDOWN
      ## mutato: %<count>d survivors

      | where | mutant | outcome |
      |---|---|---|
      %<rows>s
    MARKDOWN
    private_constant :FORMATS, :SUMMARY

    def self.command(level, verdict, outcome)
      file, line, col, description = outcome.fetch_values(:file, :line, :col, :description)
      "::#{level} file=#{file},line=#{line},col=#{col},title=mutato::#{verdict}: #{description}"
    end

    def self.line(outcome)
      file, line, col, description = outcome.fetch_values(:file, :line, :col, :description)
      "#{file}:#{line}:#{col}: #{verdict(outcome)}: #{description}"
    end

    def self.verdict(outcome)
      Mode.unreached?(outcome) ? outcome.fetch(:outcome) : "survived"
    end

    def self.step_summary(survivors)
      path = ENV.fetch("GITHUB_STEP_SUMMARY", nil)
      return unless path && survivors.any?

      rows = survivors.map { |outcome| row(outcome) }
      File.write(path, format(SUMMARY, count: survivors.size, rows: rows.join("\n")), mode: "a")
    end

    # GitHub splits table cells on every pipe, inside backticks too, unless escaped.
    def self.row(outcome)
      file, line, description = outcome.fetch_values(:file, :line, :description)
      "| `#{file}:#{line}` | #{description.gsub("|", "\\|")} | #{verdict(outcome)} |"
    end

    def initialize(console)
      @console = console
    end

    def show(outcomes, format)
      style = FORMATS[format]
      public_send(style, outcomes) if style
    end

    def github(outcomes)
      survivors = Mode.survivors(outcomes)
      survivors.each { |outcome| warning(outcome) }
      notices(outcomes)
      Annotations.step_summary(survivors)
    end

    def plain(outcomes)
      Mode.survivors(outcomes).each { |outcome| @console.out(Annotations.line(outcome)) }
    end

    private

    def warning(outcome)
      @console.out(Annotations.command("warning", Annotations.verdict(outcome), outcome))
    end

    def notices(outcomes)
      timeouts = outcomes.select { |outcome| outcome.fetch(:outcome) == :timeout }
      timeouts.each { |outcome| @console.out(Annotations.command("notice", "timeout", outcome)) }
    end
  end
end
