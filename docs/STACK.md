# Stack

## Used

| Tool | Why |
|---|---|
| Elixir 1.20 on Erlang/OTP 29 | The language and runtime the library targets. |
| Mix | Build tool: `mix deps.get`, `mix compile`, `mix test`, `mix run`. |
| Elixir standard library | The only runtime dependency. The JSON output uses the `JSON` module. |
| ExUnit | Unit tests, doctests and the CLI tests. |
| StreamData (`ExUnitProperties`) | Property tests over generated text in `text_properties_test.exs`. |

## Not used

The library has no runtime dependencies and no network client, database or process supervisor.
