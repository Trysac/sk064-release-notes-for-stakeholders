# release-notes-for-stakeholders

Turns a git log and an optional ticket CSV into customer-facing release notes and an executive summary, grouped by impact, in plain language, with breaking changes flagged. The tool works on files only: no network, no environment reads, no execution of the analysed code. Output is deterministic: the same input gives byte-identical output.

The repository holds an Elixir CLI (`Trysac.ReleaseNotesForStakeholders.CLI`), a lite agent skill in `skill/release-notes-for-stakeholders/` that runs without building anything, and the documentation.

## Install

```sh
mix deps.get
mix compile
```

The CLI runs through `mix run`. The lite skill scripts need only a POSIX shell.

## Usage

The log has one commit per line, produced by `git log --pretty=format:'%h|%an|%s'`. Tickets are an optional `id,title` CSV. Add `ACTION: ...` to a breaking subject to state the action required from customers.

```sh
mix run -e 'Trysac.ReleaseNotesForStakeholders.CLI.main(System.argv())' -- \
  build test/fixtures/mixed-log.txt --tickets test/fixtures/tickets.csv
```

```text
## Summary
4 changes: 2 new, 1 improved, 1 fixed. ...
## New
- Export reports as CSV (#101)
- Remove the v1 export API
## Improved
- Speed up dashboard loading for large accounts
## Fixed
- Retries no longer create duplicate invoices (PAY-7)
## Breaking changes
- **Breaking:** Remove the v1 export API. Action required: switch to the v2 export API before March.
```

## Public API

- `Trysac.ReleaseNotesForStakeholders.CLI.run/1` and `main/1`: the commands `build <log> [--tickets csv] [--audience customer|exec] [--format json|md]`, `check <notes.md> [--format json|md]` and `rules [--format json|md]`.
- `Trysac.ReleaseNotesForStakeholders.Log.parse/1` and `parse_tickets/1`: return `{:ok, value}` or `{:error, %Error{}}`.
- `Trysac.ReleaseNotesForStakeholders.Notes.build/2`, `render/2`, `to_json/1` and `check/1`.
- `Trysac.ReleaseNotesForStakeholders.Text.normalize/1`: raises `BlankInputError` on blank input.
- `Trysac.ReleaseNotesForStakeholders.Rules.catalog/0` lists the seven rules.

Errors carry a code such as `empty_log`, `malformed_line`, `malformed_ticket`, `input_too_large` or `file_error`. Error messages are capped at 200 characters.

Limits: an input may be at most 5,000,000 bytes, and a log may have at most 50,000 lines. Ticket rows need at least two fields.

Rules: SK064-R01 jargon in an entry; R02 a commit with no ticket and no real description; R03 a breaking change without a stated action; R04 a summary without impact; R05 person names in customer notes; R06 a duplicate entry; R07 empty notes. The jargon, name and duplicate checks are heuristics and can miss or over-report.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | No findings |
| 1 | Findings (rules SK064-R01 to SK064-R07) |
| 2 | Usage or input error (bad flag, unreadable, empty or oversized input) |

## Security

See [docs/SECURITY.md](docs/SECURITY.md) for the threat model and its limits.
