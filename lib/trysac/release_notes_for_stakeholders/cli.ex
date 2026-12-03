defmodule Trysac.ReleaseNotesForStakeholders.CLI do
  @moduledoc """
  Command line entry point (`relnotes`): `build`, `check` and `rules`.

  `run/1` is pure with respect to the process: it returns `{exit_code, stdout, stderr}`.
  Exit codes: 0 no findings, 1 findings, 2 usage or input error. No network, no env reads.
  """

  alias Trysac.ReleaseNotesForStakeholders.Error
  alias Trysac.ReleaseNotesForStakeholders.Log
  alias Trysac.ReleaseNotesForStakeholders.Notes
  alias Trysac.ReleaseNotesForStakeholders.Rules

  @usage "usage: relnotes build <git-log> [--tickets csv] [--audience customer|exec] " <>
           "[--format json|md] | relnotes check <notes.md> [--format json|md] | relnotes rules"

  @type result :: {0 | 1 | 2, String.t(), String.t()}

  @doc "Runs a command and returns `{exit_code, stdout, stderr}`."
  @spec run([String.t()]) :: result()
  def run(argv) when is_list(argv) do
    {opts, args, invalid} =
      OptionParser.parse(argv, strict: [tickets: :string, audience: :string, format: :string])

    case validate(opts, invalid) do
      :ok -> dispatch(args, opts)
      {:error, %Error{} = e} -> failure(e)
    end
  end

  @doc "Runs a command, writes the output and halts with the exit code."
  @spec main([String.t()]) :: no_return()
  def main(argv) do
    {code, out, err} = run(argv)
    IO.write(out)
    IO.write(:stderr, err)
    System.halt(code)
  end

  defp validate(opts, invalid) do
    cond do
      invalid != [] -> {:error, Error.new(:usage, @usage)}
      format(opts) not in ["json", "md"] -> {:error, Error.new(:usage, "--format must be json or md")}
      audience(opts) not in ["customer", "exec"] -> {:error, Error.new(:usage, "--audience must be customer or exec")}
      true -> :ok
    end
  end

  defp format(opts), do: Keyword.get(opts, :format, "md")
  defp audience(opts), do: Keyword.get(opts, :audience, "customer")

  defp dispatch(["build", log], opts), do: build(log, opts)
  defp dispatch(["check", file], opts), do: check(file, opts)
  defp dispatch(["rules"], opts), do: rules(opts)
  defp dispatch(_, _), do: failure(Error.new(:usage, @usage))

  defp build(path, opts) do
    with {:ok, text} <- read(path),
         {:ok, commits} <- Log.parse(text),
         {:ok, tickets} <- load_tickets(Keyword.get(opts, :tickets)) do
      notes = Notes.build(commits, tickets)
      code = if notes.findings == [], do: 0, else: 1

      case format(opts) do
        "json" -> {code, Notes.to_json(notes), ""}
        "md" -> {code, Notes.render(notes, audience_atom(opts)), findings_text(notes.findings)}
      end
    else
      {:error, %Error{} = e} -> failure(e)
    end
  end

  defp check(path, opts) do
    with {:ok, text} <- read(path),
         {:ok, findings} <- Notes.check(text) do
      code = if findings == [], do: 0, else: 1

      case format(opts) do
        "json" -> {code, JSON.encode!(%{findings: findings}) <> "\n", ""}
        "md" -> {code, findings_md(findings), ""}
      end
    else
      {:error, %Error{} = e} -> failure(e)
    end
  end

  defp rules(opts) do
    catalog = Rules.catalog()

    case format(opts) do
      "json" -> {0, JSON.encode!(%{rules: catalog}) <> "\n", ""}
      "md" -> {0, Enum.map_join(catalog, "", &"- #{&1.id}: #{&1.title}\n"), ""}
    end
  end

  defp audience_atom(opts), do: if(audience(opts) == "exec", do: :exec, else: :customer)

  defp load_tickets(nil), do: {:ok, %{}}

  defp load_tickets(path) do
    with {:ok, text} <- read(path), do: Log.parse_tickets(text)
  end

  defp read(path) do
    case File.stat(path) do
      {:ok, %{size: size}} when size > 5_000_000 ->
        {:error, Error.new(:input_too_large, "file exceeds #{Log.max_bytes()} bytes")}

      {:ok, _} ->
        case File.read(path) do
          {:ok, content} -> {:ok, content}
          {:error, reason} -> {:error, file_error(path, reason)}
        end

      {:error, reason} ->
        {:error, file_error(path, reason)}
    end
  end

  defp file_error(path, reason) do
    Error.new(:file_error, "cannot read #{String.slice(path, 0, 80)}: #{reason |> :file.format_error() |> to_string()}")
  end

  defp failure(%Error{code: code, message: message}) do
    {2, "", "error (#{code}): #{message}\n"}
  end

  defp findings_text(findings) do
    Enum.map_join(findings, "", &"#{&1.ref}: #{&1.rule} #{&1.message}\n")
  end

  defp findings_md([]), do: "No findings.\n"

  defp findings_md(findings),
    do: "# Findings\n\n" <> Enum.map_join(findings, "", &"- #{&1.ref}: #{&1.rule} #{&1.message}\n")
end
