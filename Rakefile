# frozen_string_literal: true

require "bundler/gem_tasks"
require "json"
require "open3"
require "reek/rake/task"
require "rspec/core/rake_task"
require "rubocop/rake_task"

SOURCES = FileList["{lib,spec}/**/*.rb", "exe/*", "Rakefile", "Gemfile"]
  .exclude("spec/fixtures/**/*")
# Today's count: raise it with the specs, at the latest when there are a tenth more.
EXAMPLES = 697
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
  task.options = %w[--config .rubocop.yml]
end
Reek::Rake::Task.new do |task|
  task.source_files = SOURCES
end

# What the gate checks that the tools do not check themselves.
module Gate
  def self.files_inspected
    command = %w[bundle exec rubocop --config .rubocop.yml --list-target-files]
    files, = Open3.capture2(*command)
    files.lines(chomp: true)
  end

  # license_finder leaves out a gem that the Gemfile also names in an ignored group.
  def self.shipped_without_license
    command = %w[bundle exec license_finder report --quiet --format json]
    report, = Open3.capture2(*command)
    listed = JSON.parse(report, allow_duplicate_key: false).fetch("dependencies")
    shipped = Bundler.definition.specs_for([:default])
    shipped.map(&:name) - listed.map { |gem| gem.fetch("name") }
  end
end

desc "Check that RuboCop reads every file"
task :files do
  unread = SOURCES.to_a - Gate.files_inspected
  abort "RuboCop leaves out #{unread.join(", ")}: mend AllCops or SOURCES" if unread.any?
end

desc "Check for duplicated code"
task :flay do
  require "flay"
  flay = Flay.run(SOURCES.to_a)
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

task default: %i[spec rubocop files reek flay audit licenses mutants]
