defmodule Trysac.ReleaseNotesForStakeholders.Log do
  @moduledoc """
  Parser of the documented git log format and of the ticket CSV.

  Log format: one commit per line, `hash|author|subject`, for example
  `git log --pretty=format:'%h|%an|%s'`. The subject may follow Conventional Commits
  (`type(scope)!: description`). A trailing `ACTION: text` states the action required
  for a breaking change. Blank lines and lines starting with `#` are ignored.

  Ticket CSV: `id,title[,description]` with an optional `id,...` header line.
  """

  alias Trysac.ReleaseNotesForStakeholders.Error

  @max_bytes 5_000_000
  @max_lines 50_000

  @type commit :: %{
          hash: String.t(),
          author: String.t(),
          type: String.t(),
          scope: String.t() | nil,
          text: String.t(),
          breaking: boolean(),
          action: String.t() | nil,
          ticket: String.t() | nil
        }

  @doc "Maximum accepted input size in bytes."
  @spec max_bytes() :: pos_integer()
  def max_bytes, do: @max_bytes

  @doc "Parses a git log; an empty or malformed log returns an error."
  @spec parse(String.t()) :: {:ok, [commit()]} | {:error, Error.t()}
  def parse(text) when is_binary(text) do
    if byte_size(text) > @max_bytes do
      {:error, Error.new(:input_too_large, "git log exceeds #{@max_bytes} bytes")}
    else
      text |> nonblank_lines() |> Enum.reject(fn {l, _} -> String.starts_with?(l, "#") end) |> parse_lines()
    end
  end

  @doc "Parses a ticket CSV into a map of ticket id (without leading `#`) to title."
  @spec parse_tickets(String.t()) :: {:ok, %{String.t() => String.t()}} | {:error, Error.t()}
  def parse_tickets(text) when is_binary(text) do
    if byte_size(text) > @max_bytes do
      {:error, Error.new(:input_too_large, "ticket file exceeds #{@max_bytes} bytes")}
    else
      results = text |> nonblank_lines() |> drop_header() |> Enum.map(&ticket_row/1)

      case Enum.find(results, &match?({:error, _}, &1)) do
        nil -> {:ok, Map.new(results, fn {:ok, {k, v}} -> {k, v} end)}
        err -> err
      end
    end
  end

  defp nonblank_lines(text) do
    text
    |> String.split(~r/\R/)
    |> Enum.with_index(1)
    |> Enum.map(fn {l, n} -> {String.trim(l), n} end)
    |> Enum.reject(fn {l, _} -> l == "" end)
  end

  defp drop_header([{first, _} | rest] = rows) do
    if Regex.match?(~r/^id\s*,/i, first), do: rest, else: rows
  end

  defp drop_header([]), do: []

  defp ticket_row({line, n}) do
    case String.split(line, ",", parts: 3) do
      [id, title | _] ->
        id = id |> unquote_cell() |> String.trim_leading("#")
        title = unquote_cell(title)

        if id == "" or title == "" do
          {:error, Error.new(:malformed_ticket, "ticket line #{n} needs an id and a title")}
        else
          {:ok, {id, title}}
        end

      _ ->
        {:error, Error.new(:malformed_ticket, "ticket line #{n} must be id,title")}
    end
  end

  defp unquote_cell(cell), do: cell |> String.trim() |> String.trim("\"") |> String.trim()

  defp parse_lines([]), do: {:error, Error.new(:empty_log, "git log has no commits")}

  defp parse_lines(lines) when length(lines) > @max_lines do
    {:error, Error.new(:input_too_large, "git log exceeds #{@max_lines} commits")}
  end

  defp parse_lines(lines) do
    results = Enum.map(lines, fn {l, n} -> parse_line(l, n) end)

    case Enum.find(results, &match?({:error, _}, &1)) do
      nil -> {:ok, Enum.map(results, fn {:ok, c} -> c end)}
      err -> err
    end
  end

  defp parse_line(line, n) do
    case String.split(line, "|", parts: 3) do
      [hash, author, subject] ->
        hash = String.trim(hash)
        subject = String.trim(subject)

        if hash == "" or subject == "" do
          {:error, Error.new(:malformed_line, "line #{n} needs a hash and a subject")}
        else
          {:ok, build_commit(hash, String.trim(author), subject)}
        end

      _ ->
        {:error, Error.new(:malformed_line, "line #{n} must be hash|author|subject")}
    end
  end

  defp build_commit(hash, author, subject) do
    {type, scope, bang, desc} = split_subject(subject)
    {body, action} = split_action(desc)

    ticket =
      case Regex.run(~r/#\d+|\b[A-Z][A-Z0-9]+-\d+\b/, subject) do
        [t | _] -> t
        nil -> nil
      end

    %{
      hash: hash,
      author: author,
      type: type,
      scope: scope,
      text: clean(body),
      breaking: bang or Regex.match?(~r/BREAKING[ -]CHANGE/i, subject),
      action: action,
      ticket: ticket
    }
  end

  defp split_subject(subject) do
    re = ~r/^(?<type>[a-zA-Z]+)(?:\((?<scope>[^)]*)\))?(?<bang>!)?:\s*(?<desc>.*)$/

    case Regex.named_captures(re, subject) do
      %{"type" => t, "scope" => s, "bang" => b, "desc" => d} ->
        {String.downcase(t), blank_to_nil(s), b == "!", d}

      nil ->
        {"other", nil, false, subject}
    end
  end

  defp split_action(desc) do
    case Regex.split(~r/\s*ACTION:\s*/i, desc, parts: 2) do
      [body, action] -> {body, action |> clean() |> blank_to_nil()}
      [body] -> {body, nil}
    end
  end

  defp clean(text) do
    text
    |> String.replace(~r/#\d+|\b[A-Z][A-Z0-9]+-\d+\b/, "")
    |> String.replace(~r/BREAKING[ -]CHANGE:?/i, "")
    |> String.replace(~r/\(\s*\)|\[\s*\]/, "")
    |> String.replace(~r/\s+/, " ")
    |> String.replace(~r/^[\s\-:,]+|[\s\-:,]+$/, "")
  end

  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value
end
