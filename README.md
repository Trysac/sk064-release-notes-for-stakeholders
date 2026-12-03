# release-notes-for-stakeholders

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/Trysac/sk064-release-notes-for-stakeholders/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/sk064-release-notes-for-stakeholders/actions/workflows/ci.yml)

Turn a git log and ticket export into customer-facing release notes and an executive summary, grouped by impact with plain language and flagged breaking changes. File-only

## Problem

Describe in two or three sentences the concrete problem this utility solves, who hits it, and what
they do today without it. Replace this paragraph when the first real feature lands.

## Install

```elixir
# mix.exs
def deps do
  [{:trysac_release_notes_for_stakeholders, "~> 0.1"}]
end
```

Until it is published on Hex, point the dependency at a release tag:
`{:trysac_release_notes_for_stakeholders, git: "https://github.com/Trysac/sk064-release-notes-for-stakeholders", tag: "v0.1.0"}`. Requires Elixir 1.20 or newer on
Erlang/OTP 29. No dependencies outside the Elixir standard library.

## Usage

```elixir
# normalize trims surrounding whitespace and lower-cases the text.
Trysac.ReleaseNotesForStakeholders.Text.normalize("  Hello World ")
#=> "hello world"

# Blank input is rejected explicitly instead of returning an empty string.
Trysac.ReleaseNotesForStakeholders.Text.normalize("   ")
#=> ** (Trysac.ReleaseNotesForStakeholders.BlankInputError) input is blank
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) and [decisions](docs/decisions/)
- [Testing](docs/TESTING.md) and [security](docs/SECURITY.md)
- [Project record](docs/PROJECT.md) and [stack](docs/STACK.md)
- [Changelog](CHANGELOG.md) and [contributing guide](CONTRIBUTING.md)

## License

[MIT](LICENSE) (c) 2026 Miguel Gomez
