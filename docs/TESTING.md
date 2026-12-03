# Testing

## Running

```sh
mix test
```

`test/test_helper.exs` calls `ExUnit.start()`. ExUnit runs the tests in random order and prints the seed; `mix test --seed <n>` repeats a run, property tests included.

## Test files

All tests live in `test/trysac/release_notes_for_stakeholders/`, one `ExUnit.Case` module per file:

- `acceptance_test.exs`: the `--format json` and `--format md` flags run against the mixed log; the README contains the `## Install`, `## Usage` and `## Exit codes` headings and is at most 71 lines; the lite skill file contains the phrase 'Use when'.
- `cli_test.exs`: the `build`, `check`, `rules` commands and usage errors. It covers exit codes 0, 1 and 2, the `--audience exec` and `--format json` output, byte-identical output across two runs, oversized files and missing or unreadable inputs.
- `log_test.exs`: parsing of conventional subjects, scope, bang, `ACTION:` and ticket references; non-conventional subjects; malformed lines; the empty log; input size limits; ticket CSV parsing and malformed ticket rows; the error message cap.
- `notes_test.exs`: grouping and ticket linking on the mixed fixture; one positive and one negative case for each of R01, R02, R03, R05, R06 and R07; rendering of the customer and executive versions; `check/1` on the good and bad notes fixtures; the `Rules` helper functions.
- `rules_edge_test.exs`: edge cases for R03 and R05 (names inside other words, the word 'transaction', the word 'breaking' inside another word).
- `text_test.exs`: `Text.normalize/1` (trimming, lower-casing of ASCII letters, `BlankInputError`), the doctests of `Text`, and that the library exposes a semantic version.
- `text_properties_test.exs`: property tests of `Text.normalize/1`: idempotence, no surrounding whitespace, no ASCII upper-case letters.

## Fixtures

Fixtures are in `test/fixtures/`: `mixed-log.txt` (a log with feature, fix, performance, breaking and internal commits), `tickets.csv`, `notes-good.md` and `notes-bad.md`. The sample log is inert data and is never executed. Tests that need an extra file write it into a temporary directory with the `@tag :tmp_dir` option.
