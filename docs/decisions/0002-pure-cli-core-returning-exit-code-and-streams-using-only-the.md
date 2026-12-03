# Pure CLI core returning exit code and streams, using only the standard library

Status: accepted (generated, pending human review)

## Context

The skill needs a deterministic, file-only CLI producing customer and executive release notes plus rule findings. mix.exs is factory-owned, so no escript or extra dependencies can be configured.

## Decision

Implement parsing (Log), heuristics (Rules), notes building, rendering and checking (Notes) as pure modules. CLI.run/1 returns {exit_code, stdout, stderr} and CLI.main/1 only performs I/O and halts. JSON uses the built-in JSON module. Regexes are built inside functions, never module attributes. Inputs are capped at 5 MB and 50 000 commits and fail with a typed Error carrying a stable code.

## Consequences

Output is byte-identical across runs and easy to test without I/O. The CLI is invoked via mix run rather than a standalone binary. Rules are heuristics (fixed jargon list, name patterns) and can produce false positives, documented in docs/rules.md.
