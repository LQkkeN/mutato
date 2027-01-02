# frozen_string_literal: true

require "bundler/gem_tasks"
require "json"
require "open3"
require "reek/rake/task"
require "rspec/core/rake_task"
require "rubocop/rake_task"

# Otherwise only ASCII can be read where the locale is C, as in a bare container.
Encoding.default_external = Encoding::UTF_8
# Every Ruby file git does not ignore, in any folder, the hidden ones too. The fixtures are the
# specs' input.
WANTED = %w[*.rb *.gemspec exe/* Rakefile Gemfile :!vendor :!spec/fixtures].freeze
LISTED, GIT = Open3.capture2("git", "ls-files", "-z", "-co", "--exclude-standard", "--", *WANTED)
abort "git lists no files" unless GIT.success?
SOURCES = FileList[*LISTED.split("\0")].existing
# Today's count: raise it with the specs, at the latest when there are a tenth more.
EXAMPLES = 701
# Just below today's 1632: the database rarely shrinks.
ADVISORIES = 1600

# The fixture project's own specs are run by mutato, not by rake.
RSpec::Core::RakeTask.new(:spec) do |task|
  task.exclude_pattern = "spec/fixtures/**/*_spec.rb"
  task.rspec_opts = "--format progress --format json --out tmp/spec.json"
  # Ahead of .rspec, which loads spec_helper and its helpers.
  task.ruby_opts = "-r./spec/every_line_runs.rb"
end
# RSpec exits 0 with examples pending, left out, or no longer found.
desc "Check that every example passed, and that none is gone"
task :spec do
  report = JSON.parse(File.read("tmp/spec.json"), allow_duplicate_key: false)
  passed, others = report.fetch("examples").partition { |one| one.fetch("status") == "passed" }
  abort "#{others.size} examples did not pass" if others.any?
  next if passed.size.between?(EXAMPLES, (EXAMPLES * 11).ceildiv(10))

  abort "#{passed.size} examples passed, want #{EXAMPLES} or up to a tenth more"
end

desc "Record what mutato makes of the calc fixture; git then shows what changed"
task :record do
  require_relative "spec/support/recording"
  File.write(Recording::PATH, Recording.listing)
end
RuboCop::RakeTask.new do |task|
  # Otherwise a .rubocop.yml further down decides for the files beside it.
  # It exits 0 on an offense whose cop has the severity info.
  task.options = %w[--config .rubocop.yml --fail-level info]
end
Reek::Rake::Task.new do |task|
  task.source_files = SOURCES
end
# Reek passes over a file whose name does not end in .rb, without a word.
desc "Check for code smells where the name does not say Ruby"
task :reek do
  SOURCES.reject { |path| path.end_with?(".rb") }.each do |path|
    sh "bundle", "exec", "reek", "--stdin-filename", path, in: path
  end
end

# What the gate checks that the tools do not check themselves.
module Gate
  # What git finds in the files it does not ignore, a new one too.
  def self.grep(*)
    command = %w[git -c core.quotePath=off grep --untracked -I]
    found, errors, status = Open3.capture3(*command, *)
    # It exits 1 when it finds nothing.
    abort "git grep: #{errors}" if status.exitstatus > 1

    found.lines(chomp: true)
  end

  # Each comment that switches a check off; Reek obeys one behind other words too. RuboCop refuses
  # its own.
  def self.switches
    comment = "#(.*:reek:[A-Za-z]| *:nocov:| *shellcheck +[a-z-]+=).*"
    grep("-oE", comment, "--", ":!exceptions.txt", ":!*.md", ":!vendor")
  end

  # Each file with a #! that no tool reads. ShellCheck reads *.sh and .githooks in CI: the
  # Changelog workflow names the same.
  def self.scripts_unread
    others = grep("-l", "", "--", *%w[:!*.sh :!.githooks :!vendor :!spec/fixtures]) - SOURCES.to_a
    others.select { |path| File.binread(path, 80).match?(%r{\A#! */}) }
  end

  def self.files_inspected
    command = %w[bundle exec rubocop --config .rubocop.yml --list-target-files]
    files, errors, status = Open3.capture3(*command)
    # Of a setting it drops, such as a misspelled one, RuboCop only warns. The shell warns of a
    # locale the machine lacks.
    warned = errors.lines.grep_v(/setlocale/)
    abort "listing RuboCop's files printed: #{errors}" unless status.success? && warned.empty?

    files.lines(chomp: true)
  end

  # license_finder leaves out a gem that the Gemfile also names in an ignored group.
  def self.shipped_without_license
    Bundler.definition.specs_for([:default]).map(&:name) - names_with_license
  end

  def self.names_with_license
    command = %w[bundle exec license_finder report --quiet --format json]
    report, = Open3.capture2(*command)
    gems = JSON.parse(report, allow_duplicate_key: false).fetch("dependencies")
    gems.map { |gem| gem.fetch("name") }
  end
end

desc "Check that RuboCop reads every file, RSpec every spec, and some tool every #! script"
task :files do
  inspected = Gate.files_inspected
  unread = (SOURCES.to_a - inspected) | (inspected - SOURCES.to_a)
  abort "AllCops or WANTED leaves out #{unread.join(", ")}: mend it" if unread.any?

  lost = SOURCES.grep(/_spec\.rb\z/).grep_v(%r{\Aspec/})
  abort "RSpec runs spec/ alone: move #{lost.join(", ")} there" if lost.any?

  scripts = Gate.scripts_unread
  abort "no tool reads #{scripts.join(", ")}: name it *.sh, or lint its language" if scripts.any?
end

desc "Compare the comments that switch a check off with exceptions.txt, where a reviewer sees them"
task :exceptions do
  found = Gate.switches.tally
  listed = File.foreach("exceptions.txt", chomp: true).tally
  next if found == listed

  (found.to_a - listed.to_a).each { |line, times| puts "in the code, #{times} x: #{line}" }
  (listed.to_a - found.to_a).each { |line, times| puts "in exceptions.txt, #{times} x: #{line}" }
  abort "an exception is new, changed or gone: look at it, then bring exceptions.txt in line"
end

desc "Check for duplicated code"
task :flay do
  require "flay"
  # A copy, since it empties the list it is given.
  flay = Flay.run(SOURCES.to_a.dup)
  flay.analyze
  next if flay.total.zero?

  flay.report
  abort "flay: total score #{flay.total}, must be 0"
end

# bundle-audit does not report a database without advisories.
desc "Check the locked gems against the Ruby advisory database"
task :audit do
  require "bundler/audit/database"
  sh "bundle", "exec", "bundle-audit", "update", "--quiet"
  read = Bundler::Audit::Database.new.size
  abort "#{read} advisories in the database, want #{ADVISORIES} or more" if read < ADVISORIES

  sh "bundle", "exec", "bundle-audit", "check"
end

desc "Check every gem's license against the owner's list"
task :licenses do
  sh "bundle", "exec", "license_finder", "--quiet"
  unread = Gate.shipped_without_license
  abort "no license checked for #{unread.join(", ")}: an ignored group names it" if unread.any?
end

desc "Run mutato on its own library"
task :mutants do
  # Specs tagged subprocess run mutato in another process: they cannot judge an
  # in-process mutant, and must not start another run.
  specs = "spec --exclude-pattern spec/fixtures/**/*_spec.rb --tag ~subprocess"
  ruby "exe/mutato", "run", "lib", "--spec", specs
end

task default: %i[spec rubocop files exceptions reek flay audit licenses mutants]
