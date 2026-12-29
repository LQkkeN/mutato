# frozen_string_literal: true

require "fileutils"
require "open3"

# Random edits of random files, as git shows them. No line occurs twice in a file, so the
# lines an edit added are the ones the old file lacks.
class Edits
  NAMES = [
    "lib/a.rb",
    "lib/a space.rb",
    "lib/a\ttab.rb",
    "lib/\"quoted\" \\.rb",
    "lib/caf\u00e9.rb",
    "b/lib/a.rb"
  ].freeze
  # What a line may start with that is also a part of a diff.
  STARTS = ["x = ", "+", "-", "++ b/lib/a.rb ", "-- a/lib/a.rb ", "@@ -1 +1 @@ ", "\\ ", ""].freeze
  # Neither the user's settings nor the machine's.
  GIT = { "GIT_CONFIG_GLOBAL" => File::NULL, "GIT_CONFIG_NOSYSTEM" => "1" }.freeze
  private_constant :NAMES, :STARTS, :GIT

  def self.write(path, lines)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, [*lines, ""].join("\n"))
  end

  def self.compared(path, old, new)
    added = [*new.map { |line| !old.include?(line) }, false]
    added.map.with_index(1) { |fresh, number| [path, number, fresh] }
  end

  # Every line of every new file, and one past its end: path, number, whether the edit added it.
  attr_reader :lines
  attr_reader :diff

  # Leaves the edited files in the current directory, under `new`.
  def initialize(random)
    @random = random
    @lines = NAMES.flat_map { |name| edit(name) }
    context = "-U#{random.rand(4)}"
    @diff, = Open3.capture2(GIT, "git", "diff", "--no-index", "--minimal", context, "old", "new")
  end

  # The diff with one row gone, or cut short.
  def broken
    rows = @diff.lines
    at = @random.rand(rows.size)
    rest = @random.rand(2).zero? ? [] : rows.drop(at + 1)
    [*rows.take(at), *rest].join
  end

  private

  def edit(name)
    old = original
    new = changed(old)
    Edits.write("old/#{name}", old)
    Edits.write("new/#{name}", new)
    Edits.compared("new/#{name}", old, new)
  end

  def original
    Array.new(@random.rand(12)) { |number| line(number) }
  end

  def changed(old)
    kept = old.reject { @random.rand(4).zero? }
    @random.rand(6).times do |count|
      kept.insert(@random.rand(0..kept.size), line(count + 100))
    end
    kept
  end

  def line(number)
    "#{STARTS.sample(random: @random)}#{number}"
  end
end
