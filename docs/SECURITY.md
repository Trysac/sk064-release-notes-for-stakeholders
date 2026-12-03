# Security notes

## Threat model

The Hex package is a pure library: it reads no environment variables, makes no network calls and does not execute the analysed content. Its inputs are a git log, an optional ticket CSV and notes text, all treated as untrusted.

### Defended

- **Network and environment**: no network access and no environment reads anywhere in the code.
- **Code execution**: log, ticket and notes text are parsed as data and never evaluated.
- **Resource use**: an input larger than 5,000,000 bytes is rejected with `input_too_large`, and a log with more than 50,000 lines is rejected the same way.
- **Error output**: error messages are capped at 200 characters.
- **Determinism**: the same input gives byte-identical output, so results can be compared across runs.
- **Usage errors**: unknown commands, unknown flags, invalid format values and the `all` audience exit with code 2 instead of being guessed.

### Not defended

- **File paths**: the CLI opens any path it is given. It does not restrict paths to a directory; the caller is responsible for the paths.
- **Content judgement**: the rules are text heuristics. They can miss jargon, person names and duplicates, and can flag text that is correct. A passing check does not prove the notes are accurate.
- **Accuracy of the log**: the tool reports what the log says. It cannot detect a missing or wrong commit message.
- **Ticket data**: ticket titles are used as given; the tool does not verify them against a tracker.
- **Supply chain**: the library has no runtime dependencies; the test-only dependency StreamData is not audited by this repository.

To report a vulnerability, see [SECURITY.md](../SECURITY.md).
