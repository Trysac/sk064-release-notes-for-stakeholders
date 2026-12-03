# Rules

All rules are heuristics; they flag candidates for a human to review.

## SK064-R01

**What:** an entry uses internal jargon (refactor, regex, mutex, ORM, linter, race condition...).
**Why:** customers and leadership do not know these terms.
**Fix:** rewrite the entry in terms of what the customer sees.
**Caveat:** a fixed word list; domain terms outside it are not detected.

## SK064-R02

**What:** a commit has no ticket and fewer than three words of description.
**Why:** there is not enough information to write a clear entry.
**Fix:** link a ticket or describe the change.
**Caveat:** word count is a proxy for quality.

## SK064-R03

**What:** a breaking change has no required action (build), or a notes line mentions
"breaking" without "action" (check).
**Why:** customers must know what to do.
**Fix:** add `ACTION: ...` to the commit subject, or an `Action required:` clause.
**Caveat:** check is textual.

## SK064-R04

**What:** the summary section never mentions impact.
**Why:** leadership reads the summary first and needs the effect on customers.
**Fix:** add an `Impact:` sentence.
**Caveat:** only the word `impact` is looked for.

## SK064-R05

**What:** customer notes name people (handles, credit phrases, commit authors).
**Why:** release notes should not credit or expose individuals.
**Fix:** remove the name.
**Caveat:** `by First Last` and credit phrases are matched by pattern; some false positives.

## SK064-R06

**What:** two entries have the same text after normalization.
**Why:** repeated entries add noise.
**Fix:** merge or remove the duplicate.
**Caveat:** only identical wording is detected.

## SK064-R07

**What:** the notes contain no entries.
**Why:** an empty release note is almost always a mistake.
**Fix:** check the log range; internal-only commits are not listed.
**Caveat:** an empty log file is a usage error (exit 2), not R07.
