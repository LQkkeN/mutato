# frozen_string_literal: true

require "stringio"
require_relative "../spec_helper"

RSpec.describe Mutato::Diff do
  subject(:diff) { described_class.new(text) }

  let(:project) { Scratch.dir }
  let(:text) do
    <<~DIFF
      --- a/lib/a.rb
      +++ b/lib/a.rb
      @@ -3,4 +3,5 @@
       context
      -removed
      +added one
      +added two
       context
      \u0020
      --- a/lib/b.rb
      +++ b/lib/b.rb
      @@ -10 +10 @@
      -old
      +new
    DIFF
  end

  around { |example| Dir.chdir(project, &example) }

  before do
    FileUtils.mkdir_p("lib")
    FileUtils.touch(["lib/a.rb", "lib/b.rb", "lib/c.rb", "lib/caf\u00e9 \"1\".rb"])
  end

  def reading(*rows)
    described_class.new(rows.join("\n"))
  end

  def header(path)
    "--- a/lib/a.rb\n+++ #{path}\n@@ -1 +1 @@\n-x = 1\n+x = 2\n"
  end

  it("counts an added line") { expect(diff).to be_touches("lib/a.rb", 4..4) }
  it("counts the next added line") { expect(diff).to be_touches("lib/a.rb", 5..5) }
  it("skips the context before") { expect(diff).not_to be_touches("lib/a.rb", 3..3) }
  it("skips the context after") { expect(diff).not_to be_touches("lib/a.rb", 6..7) }
  it("reads a hunk without counts") { expect(diff).to be_touches("lib/b.rb", 10..10) }
  it("does not let a removed line advance") { expect(diff).not_to be_touches("lib/b.rb", 11..11) }
  it("knows nothing of other files") { expect(diff).not_to be_touches("lib/c.rb", 1..100) }
  it("reads a path with ./ as the same file") { expect(diff).to be_touches("./lib/a.rb", 4..4) }

  it "reads an absolute path as the same file" do
    expect(diff).to be_touches(File.expand_path("lib/a.rb"), 4..4)
  end

  it "reads a path through a link as the same file" do
    File.symlink("lib", "app")
    expect(diff).to be_touches("app/a.rb", 4..4)
  end

  {
    "with a timestamp, as diff -u and hg print it" => "b/lib/a.rb\t2026-10-02 14:00:33.158 +0000",
    "with git's mnemonic prefix" => "w/lib/a.rb",
    "without a prefix" => "lib/a.rb",
    "with a carriage return" => "b/lib/a.rb\r",
    "quoted" => '"b/lib/a.rb"',
    "quoted, with a timestamp" => "\"b/lib/a.rb\"\t2026-10-02"
  }.each do |what, path|
    it "reads a name #{what}" do
      expect(described_class.new(header(path))).to be_touches("lib/a.rb", 1..1)
    end
  end

  it "reads the bytes git escapes in a name" do
    escaped = described_class.new(header('"b/lib/caf\303\251 \"1\".rb"'))
    expect(escaped).to be_touches("lib/caf\u00e9 \"1\".rb", 1..1)
  end

  it "finds a file whose name another locale decoded" do
    accented = "lib/caf\u00e9 \"1\".rb"
    decoded = accented.dup.force_encoding(Encoding::US_ASCII)
    expect(described_class.new(header("b/#{accented}"))).to be_touches(decoded, 1..1)
  end

  it "reads a name without a prefix whose directory looks like one" do
    FileUtils.mkdir_p("b")
    FileUtils.touch("b/calc.rb")
    expect(described_class.new(header("b/calc.rb"))).to be_touches("b/calc.rb", 1..1)
  end

  it "passes over a link to nowhere" do
    File.symlink("/nowhere/at/all", "secrets")
    link = "--- /dev/null\n+++ b/secrets\n@@ -0,0 +1 @@\n+/nowhere/at/all\n\\ No newline\n"
    expect(described_class.new("#{text}#{link}")).to be_touches("lib/a.rb", 4..4)
  end

  it "reads past a byte that is not UTF-8" do
    stray = described_class.new(text.sub("removed", "removed \xff"))
    expect(stray).to be_touches("lib/b.rb", 10..10)
  end

  it "takes an added line that looks like a header for a line" do
    tricky = <<~DIFF
      --- a/lib/a.rb
      +++ b/lib/a.rb
      @@ -1,2 +1,3 @@
      --- b/lib/b.rb
      +++ b/lib/b.rb
      +@@ -9 +9 @@
       x
    DIFF
    expect(described_class.new(tricky)).to be_touches("lib/a.rb", 2..2)
  end

  {
    "takes an empty row for context, as editors leave it" => ["@@ -1,2 +1,3 @@", " x", "", "+y"],
    "passes over a missing last newline" => ["@@ -1 +1,3 @@", "-x", "\\ No", "+x", "+x", "+y"],
    "passes over a property after a hunk" => ["@@ -2,0 +3 @@", "+x", "", "## -0,0 +1 ##", "+LF"]
  }.each do |what, rows|
    it(what) do
      expect(reading("+++ lib/a.rb", *rows)).to be_touches("lib/a.rb", 3..3)
    end
  end

  {
    "a file's hunks, also from several diffs" => "b/lib/a.rb",
    "what a file and a link to it got" => "b/lib/link.rb"
  }.each do |what, path|
    it "adds up #{what}" do
      File.symlink("a.rb", "lib/link.rb")
      both = described_class.new("#{text}#{header(path)}")
      expect(both).to be_touches("lib/a.rb", 1..1).and(be_touches("lib/a.rb", 4..4))
    end
  end

  {
    "nothing" => [""],
    "blank lines" => ["", " "],
    "a file renamed" => ["diff --git a/x.rb b/y.rb", "rename from x.rb", "rename to y.rb"],
    "a file deleted" => ["--- a/x.rb", "+++ /dev/null", "@@ -1 +0,0 @@", "-x"],
    "a property, by Subversion" => ["Index: x", "--- x", "+++ x", "", "## -0,0 +1 ##", "+LF"],
    "a binary file, by Mercurial" => ["diff -r 0123456789ab x.png", "Binary file has changed"],
    "a submodule" => ["Submodule sub 1234567..89abcde:", "  > A commit"]
  }.each do |what, rows|
    it "finds no lines in a diff of #{what}" do
      expect(reading(*rows)).not_to be_touches("lib/a.rb", 1..100)
    end
  end

  {
    "text that is no diff" => [["lib/a.rb | 2 +-", "no diff --git "], "no unified diff"],
    "a diff in another format" => [["diff -r old new", "1c1", "< a", "> b"], "no unified diff"],
    "a merge's combined diff" => [["+++ b/lib/a.rb", "@@@ -1 -1 +1 @@@"], "line 2: not a hunk"],
    "a hunk under half a header" => [["+++ lib/a.rb", "--- a/b", "@@ -1 +1 @@"], "line 3: a hunk"],
    "a hunk cut short" => [["+++ b/lib/a.rb", "@@ -1 +1,2 @@", "-x", "+y"], "ends inside a hunk"],
    "a hunk's counts cut short" => [["+++ b/lib/a.rb", "@@ -1 +1"], "line 2: not a hunk"],
    "a header cut after the old name" => [["Index: b", "--- a/b", "++"], "ends inside a file"],
    "a header cut after the new name" => [["+++ lib/a.rb", "@"], "ends inside a file"],
    "a row of no hunk" => [["+++ b/lib/a.rb", "@@ -1 +1 @@", "{+y+}"], "line 3: not part"],
    "a hunk with a row too many" => [["+++ lib/a.rb", "@@ -1,2 +1 @@", "+y", "+z"], "line 4: not"],
    "a hunk with a row after it" => [["+++ lib/a.rb", "@@ -0,0 +1 @@", "+", "+"], "line 4: not"],
    "a name with a NUL" => [['+++ "b/a\000"', "@@ -0,0 +1 @@", "+x"], "1 of its files"],
    "a name with more than a byte" => [['+++ "b/a\777"', "@@ -0,0 +1 @@", "+x"], "here: \"a777\""]
  }.each do |what, (rows, reason)|
    it "refuses #{what}" do
      expect { reading(*rows) }
        .to raise_error(having_attributes(class: Mutato::Abort, code: 1, message: include(reason)))
    end
  end

  it "names three of the files not here, as they are written" do
    names = ["sub/caf\u00e9.rb", "sub/b.rb", "sub/c.rb", "sub/d.rb"]
    rows = names.flat_map { |name| ["+++ b/#{name}", "@@ -0,0 +1 @@", "+x"] }
    named = names.first(3).map(&:inspect)
    expect { reading(*rows) }
      .to raise_error(Mutato::Abort, include(": 4 of its files are not here: #{named.join(", ")};"))
  end

  describe ".read" do
    it "reads standard input for -" do
      allow($stdin).to receive(:read).and_return(text)
      expect(described_class.read("-")).to be_touches("lib/b.rb", 10..10)
    end

    it "reads a file" do
      File.write("changes.diff", text)
      expect(described_class.read("changes.diff")).to be_touches("lib/b.rb", 10..10)
    end

    it "refuses a file that cannot be read" do
      expect { described_class.read("nowhere.diff") }
        .to raise_error(Mutato::Abort, /\A--diff: No such file or directory.*nowhere\.diff\z/)
    end
  end
end
