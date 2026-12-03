# Project record

## Objective

Turn a git log and an optional ticket export into customer-facing release notes and an executive summary, grouped by impact, with plain language and flagged breaking changes. The tool works on files only, with no network access.

## Scope

- In scope: the `build`, `check` and `rules` commands of the CLI, the public functions documented in [README.md](../README.md), and the lite agent skill that runs without building.
- Out of scope: calculating the semantic version, writing CHANGELOG.md, and publishing to external channels or tools.

## Timeline

| Date | Event |
|---|---|
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Measured values only; a value that has not been measured stays "pending measurement".

| Metric | Value |
|---|---|
| Tokens (input / output) | 593135 / 77358 |
| Hours (human) | pending measurement |
| Cost (USD) | 0.9337 |

## Factory run sk064 (measured from API usage)

| Date (UTC) | Phase | Model | Batch | Input | Output | Cache write | Cache read | Cost (USD) |
|---|---|---|---|---|---|---|---|---|
| 2026-12-03 | generation | claude-sonnet-5-5 | yes | 4777 | 55359 | 6615 | 0 | 0.2948 |
| 2026-12-03 | fix-1 | claude-sonnet-5-5 | no | 10 | 5292 | 24305 | 125801 | 0.2424 |
| 2026-12-03 | fix-2 | claude-sonnet-5-5 | no | 12 | 1709 | 10090 | 103039 | 0.0978 |
| 2026-12-03 | audit | claude-sonnet-5-5 | no | 12 | 3626 | 22885 | 117117 | 0.1052 |
| 2026-12-03 | fix-3 | claude-sonnet-5-5 | no | 20 | 3259 | 17185 | 222547 | 0.1874 |
| 2026-12-03 | docs | claude-haiku-5-5 | no | 19800 | 8113 | 0 | 0 | 0.0060 |

Total: $0.9337. Prices: Anthropic list prices. Providers serve the current version of each model id, so the date tells which version answered; versions, launch stages and price sources per line are in the factory's model register (docs/MODELS.md).
