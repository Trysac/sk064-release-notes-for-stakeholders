# Architecture

## Purpose

The Hex package `trysac_release_notes_for_stakeholders` (module `Trysac.ReleaseNotesForStakeholders`) turns a git log and an optional ticket export into customer-facing release notes and an executive summary. It groups entries by impact, uses plain language and flags breaking changes. It works on files only.

## Shape

```text
caller code --> Trysac.ReleaseNotesForStakeholders.CLI   (command dispatch, exit codes)
                    |
                    +-- Log     (parse log lines and ticket CSV, size limits)
                    +-- Notes   (build sections, breaking list, summary, render, to_json, check)
                    +-- Rules   (rule catalog and text heuristics R01 to R07)
                    +-- Text    (normalize/1)
                    +-- Error   (structured error with code and capped message)
```

- The modules are functions over data. The library starts no processes and keeps no global state.
- The CLI is the only module that reads files and prints output.
- `BlankInputError` is an exception defined with `defexception`, raised by `Text.normalize/1`.
- Expected failures of `Log`, `Notes.check/1` and the CLI are returned as `{:error, %Error{}}` values.

## Side effects

The library makes no network calls and reads no environment variables. The CLI reads the files it is given and writes to standard output and standard error. It does not execute the analysed content.
