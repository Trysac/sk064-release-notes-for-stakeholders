---
name: release-notes-for-stakeholders
description: "Turn a git log and ticket export into customer-facing release notes and an executive summary, grouped by impact with plain language and flagged breaking changes. File-only. Use when writing release notes or a sprint summary for customers or leadership."
metadata:
  version: "1.0.0"
---

# Release notes for stakeholders (lite)

## When to use

Use it when asked to write release notes, summarise a sprint for leadership, explain what
changed for customers, or turn a changelog into an update. Inputs are `git-log.txt` and
optionally `tickets.csv`.

## When NOT to use

- Deciding whether a change is breaking for API consumers: use api-breaking-change-policy.
- Developer-facing changelogs generated from commits: a conventional changelog tool fits better; this skill writes for customers and leadership.
- Assessing deployment risk of the release: use pr-risk-rollback or deploy-plan-rollback.
- Delivery performance reporting: use dora-delivery-metrics-review.
- Publishing the notes: the skill writes and checks text files; it does not post anywhere.

## Agent flow

1. Ask for the log (`git log --pretty=format:'%h|%an|%s'`) and an optional ticket CSV.
2. Group the commits as New, Improved, Fixed and Breaking. Use only what the log says.
3. Rewrite technical entries in the customer's language, using ticket titles when present.
4. Write an executive summary that states the impact and the risks.
5. For every breaking change, state the action required.
6. Remove people's names from customer notes.
7. Run `sh scripts/check-notes.sh notes.md` and fix every finding before publishing.

Follow `references/notes-template.md` for the layout and `references/checklist.md` for review.

## Scripts

`sh scripts/check-notes.sh <notes.md>` prints `file:line: RULE message` and exits 0 (no
findings), 1 (findings) or 2 (usage error). Rules covered: SK064-R01 (jargon), SK064-R03
(breaking without action), SK064-R07 (empty notes). It reads only the given file.

## Out of scope

Computing the semantic version, writing CHANGELOG.md and publishing anywhere.
