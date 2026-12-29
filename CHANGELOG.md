# Changelog

Notable changes for users of mutato. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.3.0] - 2026-12-29

### Changed

- `run` exits 2 also when no test reaches a mutant: uncovered, load-time or
  unloaded. They used to exit 0, so a suite that ran no test at all passed.
  They are listed under `UNREACHED`, and `--format` reports them. Accept known
  ones with `Mutato.skip`.
- `--diff` stops with exit 1 at text that is not a unified diff, a diff that
  ends inside a hunk or right after a file's name, and paths that are not in the
  current directory. They used to select nothing and exit 0.
- The step summary's table names each mutant's outcome.

### Fixed

- `--diff` reads the names git quotes, such as those with an accent, and names
  without a prefix below a directory called `a`, `b`, `c`, `i`, `o` or `w`. It no
  longer takes an added line that starts with `++ ` for a file header.
- An endless method, `def x = ...`, is judged by the tests that call it, where
  it always came out uncovered.
- An endless or one-line method that ends in a heredoc no longer stops mutato.
- Tested code no longer comes out uncovered when it is a statement with a
  heredoc that starts with an interpolation, or, on Ruby 3.2 and 3.3, an arm of
  a ternary over several lines. On every Ruby, such an arm that no test takes is
  now missed, as on one line, where it was uncovered.

## [0.2.1] - 2026-10-05

### Security

- Releases carry a provenance attestation, which 0.1.0 and 0.2.0 lack: the
  release workflow's signer failed on a json version the bundle installed.

## [0.2.0] - 2026-10-05

### Added

- Minitest 5 and 6: `--test PATHS`, or by default when there is a `test`
  directory and no `spec` one.

### Changed

- A baseline in which most of the tests that run the chosen mutants fail stops
  the run.
- `__LINE__ + 1` and the like are not mutated, nor are memo guards that test
  `defined?(@x)` or `@x.nil?`.

### Fixed

- Without `bundle exec`, below the Gemfile's directory, Bundler's switch to
  the locked version no longer restarts mutato without its arguments.
- Source files are read as UTF-8 whatever the locale.
- RSpec failure backtraces keep a project's own frames when its path contains
  `/mutato/`.
- A gem that defines the `ActiveRecord` namespace without Active Record no
  longer breaks the fork.
- Active Record on in-memory SQLite: each child gets a copy of the database,
  where it got an empty one.

## [0.1.0] - 2026-10-03

### Added

- First release: mutation testing for RSpec, on Ruby 3.2 and later.
