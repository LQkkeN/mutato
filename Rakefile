# frozen_string_literal: true

require "bundler/gem_tasks"
require "json"
require "open3"
require "reek/rake/task"
require "rspec/core/rake_task"
require "rubocop/rake_task"
require "yaml"

SOURCES = FileList["{lib,spec}/**/*.rb", "exe/*", "Rakefile", "Gemfile"]
  .exclude("spec/fixtures/**/*")
# Today's count: raise it with the specs.
EXAMPLES = 690
# Just below today's 1632: the database rarely shrinks.
ADVISORIES = 1600
# Each wins over the project's own options, and may hold --dry-run or --only.
%w[SPEC_OPTS RUBOCOP_OPTS REEK_CFG REEK_OPTS REEK_SRC].each { |name| ENV.delete(name) }

# The fixture project's own specs are run by mutato, not by rake.
RSpec::Core::RakeTask.new(:spec) do |task|
  task.exclude_pattern = "spec/fixtures/**/*_spec.rb"
  # The project's own options alone, not those at home or in .rspec-local.
  task.rspec_opts = "--options .rspec --format progress --format json --out tmp/spec.json"
end
# RSpec exits 0 with examples pending, left out, or no longer found.
desc "Check that every example passed, and that none is gone"
task :spec do
  report = JSON.parse(File.read("tmp/spec.json"), allow_duplicate_key: false)
  passed, others = report.fetch("examples").partition { |one| one.fetch("status") == "passed" }
  abort "#{others.size} examples did not pass" if others.any?
  abort "#{passed.size} examples passed, want #{EXAMPLES} or more" if passed.size < EXAMPLES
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
  # Each cop or department with each file it excludes. A pattern that matches none stays itself.
  def self.exclusions(config, inspected)
    config.except("AllCops").flat_map do |cop, settings|
      patterns = settings.is_a?(Hash) ? settings.fetch("Exclude", []) : []
      patterns.flat_map { |pattern| [cop].product(files_of(pattern, inspected)) }
    end
  end

  # A glob also matches folders, and files RuboCop never reads.
  def self.files_of(pattern, inspected)
    files = Dir.glob(pattern) & inspected
    files.empty? ? [pattern] : files
  end

  def self.files_inspected
    command = %w[bundle exec rubocop --config .rubocop.yml --list-target-files]
    files, = Open3.capture2(*command)
    files.lines(chomp: true)
  end

  # Whether the cop fires in path when the cop's own Exclude is dropped. The copy sits beside the
  # original, as RuboCop reads paths relative to the config file. It exits 1 on an offense and 2
  # when it could not run, such as on a file that is gone.
  def self.fires_without_exclusion?(config, cop, path)
    check = ".rubocop-exclusions.yml"
    File.write(check, YAML.dump(config.merge(cop => config.fetch(cop).except("Exclude"))))
    _, status = Open3.capture2("bundle", "exec", "rubocop", "-c", check, "--only", cop, path)
    status.exitstatus == 1
  ensure
    FileUtils.rm_f(check)
  end

  # Every name of the advisories bundle-audit finds when told to ignore none.
  def self.advisories_found
    results = Bundler::Audit::Scanner.new.scan_specs(ignore: [])
    results.flat_map { |result| result.advisory.identifiers }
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

# RuboCop reports neither a file it leaves out, nor an exclusion that stopped being needed.
desc "Check that RuboCop reads every file, and that each file a cop excludes still breaks it"
task :exclusions do
  # It wins over the config too, and may hold --only.
  abort "move the options in .rubocop into .rubocop.yml" if File.exist?(".rubocop")

  inspected = Gate.files_inspected
  unread = SOURCES.to_a - inspected
  abort "RuboCop leaves out #{unread.join(", ")}: mend AllCops or SOURCES" if unread.any?

  config = YAML.load_file(".rubocop.yml")
  abort "move what .rubocop.yml inherits into it" if config.keys.grep(/\Ainherit_(?:from|gem)/).any?

  Gate.exclusions(config, inspected).each do |cop, path|
    next if inspected.include?(path) && Gate.fires_without_exclusion?(config, cop, path)

    abort "#{cop} does not fire in #{path}: remove the exclusion"
  end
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

# bundle-audit reports neither a database without advisories, nor an ignore that matches nothing.
desc "Check the locked gems against the Ruby advisory database, and that every ignore is needed"
task :audit do
  require "bundler/audit/scanner"
  sh "bundle", "exec", "bundle-audit", "update", "--quiet"
  read = Bundler::Audit::Database.new.size
  abort "#{read} advisories in the database, want #{ADVISORIES} or more" if read < ADVISORIES

  stale = YAML.load_file(".bundler-audit.yml").fetch("ignore", []) - Gate.advisories_found
  abort "bundle-audit ignores #{stale.join(", ")}, which no locked gem has" unless stale.empty?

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

task default: %i[spec rubocop exclusions reek flay audit licenses mutants]
