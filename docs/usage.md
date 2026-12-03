# Usage

Run the CLI with `mix run -e 'Trysac.ReleaseNotesForStakeholders.CLI.main(System.argv())' -- <args>`.

## Commands

- `relnotes build <git-log> [--tickets csv] [--audience customer|exec] [--format json|md]`
  builds release notes. Markdown output is the customer or executive version; JSON holds
  `sections[]`, `breaking[]`, `summary` and `findings[]`. Findings are listed on stderr in
  Markdown mode.
- `relnotes check <notes.md> [--format json|md]` checks a notes file against the rules.
- `relnotes rules [--format json|md]` lists the rules.

## Input formats

Git log: one commit per line, `hash|author|subject` (`git log --pretty=format:'%h|%an|%s'`).
The subject may be a Conventional Commit. `ACTION: text` at the end of a breaking subject
states the required action. Blank lines and lines starting with `#` are ignored.

Tickets: CSV `id,title[,description]`, optional header. A commit that mentions `#101` or
`PAY-7` uses the ticket title as its customer-facing text.

Grouping: `feat` is New, `fix` is Fixed, everything else is Improved. `chore`, `ci`, `test`,
`build`, `docs` and `style` commits are left out unless breaking. Nothing is invented.

Limits: inputs over 5 000 000 bytes or logs over 50 000 commits are rejected.

## Exit codes

0 no findings, 1 findings, 2 usage or input error (including an empty log).
