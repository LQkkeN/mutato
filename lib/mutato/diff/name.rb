# frozen_string_literal: true

module Mutato
  class Diff
    ESCAPES = {
      "a" => "\a",
      "b" => "\b",
      "t" => "\t",
      "n" => "\n",
      "v" => "\v",
      "f" => "\f",
      "r" => "\r"
    }.freeze
    private_constant :ESCAPES

    # The file a `+++` row names, by the paths it may mean: with --no-prefix, `b/` is a directory.
    Name = Data.define(:paths) do
      # `+++ b/lib/a.rb`, maybe a tab and timestamp after (diff -u, hg); c/ i/ o/ w/ from git,
      # which quotes a name with a byte that is not plain ASCII.
      def self.read(row)
        name = row.delete_prefix("+++ ")
        quoted = name[/\A"((?:[^"\\]|\\.)*)"/, 1]
        name = quoted ? unescape(quoted) : name.partition("\t").first
        of(name.sub(%r{\A[abciow]/}, ""), name)
      end

      def self.of(*paths)
        new(paths.map { |path| path.force_encoding(Encoding::UTF_8) })
      end

      def self.unescape(quoted)
        quoted.gsub(/\\([0-3][0-7]{2}|.)/) do
          code = Regexp.last_match(1)
          code.size == 3 ? code.oct.chr : ESCAPES.fetch(code, code)
        end
      end

      # A link to nowhere is here too: git shows the link itself.
      def here?
        paths.any? do |path|
          !path.include?("\0") && (File.exist?(path) || File.symlink?(path))
        end
      end

      def file
        paths.find { |path| File.exist?(path) }
      end

      def to_s
        paths.first.inspect
      end
    end
    private_constant :Name
  end
end
