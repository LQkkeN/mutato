# frozen_string_literal: true

require_relative "abort"
require_relative "diff/patch"

module Mutato
  # The lines a unified diff adds, in the files as they are here.
  class Diff
    ABSENT = "--diff: %<count>d of its files are not here: %<named>s; " \
             "limit it to those that are, with a path or `git diff --relative`"
    private_constant :ABSENT

    def self.read(option)
      new(option == "-" ? $stdin.read : File.read(option))
    rescue SystemCallError => error
      raise Abort.new("--diff: #{error.message}", code: 1)
    end

    # However it is written or linked to; in bytes, as the locale decides a path's encoding.
    def self.key(path)
      File.realpath(path).b
    end

    # A path that is not here comes from another directory, or from other code than this.
    def self.refuse_absent(names)
      absent = names.reject(&:here?)
      return if absent.empty?

      named = absent.first(3).join(", ")
      raise Abort.new(format(ABSENT, count: absent.size, named:), code: 1)
    end

    def initialize(text)
      added = Patch.added(text)
      Diff.refuse_absent(added.keys)
      @lines = Hash.new { |hash, key| hash[key] = [] }
      added.each { |name, lines| add(name.file, lines) }
    end

    def touches?(file, range)
      @lines.fetch(Diff.key(file), []).any? { |line| range.cover?(line) }
    end

    private

    # A link to nowhere has no file.
    def add(file, lines)
      @lines[Diff.key(file)].concat(lines) if file
    end
  end
end
