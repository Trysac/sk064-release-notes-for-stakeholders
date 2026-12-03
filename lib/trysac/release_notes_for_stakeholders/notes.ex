defmodule Trysac.ReleaseNotesForStakeholders.Notes do
  @moduledoc """
  Builds release notes from parsed commits, renders them for customers or executives,
  and checks a notes Markdown file against the rules.
  """

  alias Trysac.ReleaseNotesForStakeholders.Error
  alias Trysac.ReleaseNotesForStakeholders.Log
  alias Trysac.ReleaseNotesForStakeholders.Rules

  @internal ~w(chore ci test tests build docs style)

  @type entry :: %{
          hash: String.t(),
          text: String.t(),
          ticket: String.t() | nil,
          breaking: boolean(),
          action: String.t() | nil,
          scope: String.t() | nil
        }
  @type notes :: %{
          sections: [%{name: String.t(), entries: [entry()]}],
          breaking: [%{hash: String.t(), text: String.t(), action: String.t() | nil}],
          summary: String.t(),
          findings: [Rules.finding()]
        }

  @doc """
  Groups commits into New, Improved and Fixed sections. Internal commits (chore, ci, test,
  build, docs, style) are left out unless breaking. Nothing is invented: every entry comes
  from a commit or from the title of its linked ticket.
  """
  @spec build([Log.commit()], %{String.t() => String.t()}) :: notes()
  def build(commits, tickets) do
    pairs =
      commits
      |> Enum.reject(&(&1.type in @internal and not &1.breaking))
      |> Enum.map(&{&1, entry(&1, tickets)})

    entries = Enum.map(pairs, &elem(&1, 1))
    sections = sections(entries)
    breaking = breaking_list(entries)

    %{
      sections: sections,
      breaking: breaking,
      summary: summary(sections, breaking),
      findings: findings(pairs, commits |> Enum.map(& &1.author) |> Enum.uniq())
    }
  end

  defp breaking_list(entries) do
    for e <- entries, e.breaking, do: %{hash: e.hash, text: e.text, action: e.action}
  end

  @doc "Renders the notes as Markdown for `:customer` or `:exec`."
  @spec render(notes(), :customer | :exec) :: String.t()
  def render(notes, :customer) do
    lines =
      ["# Release notes", "", "## Summary", "", notes.summary, ""] ++
        section_lines(notes.sections) ++ breaking_section(notes.breaking)

    String.trim_trailing(Enum.join(lines, "\n")) <> "\n"
  end

  def render(notes, :exec) do
    changes =
      case notes.sections do
        [] -> ["- None."]
        sections -> Enum.map(sections, &"- #{&1.name}: #{length(&1.entries)}")
      end

    risks =
      case notes.breaking do
        [] -> ["- No incompatible changes."]
        list -> Enum.map(list, &breaking_line/1)
      end

    lines =
      ["# Executive summary", "", "## Summary", "", notes.summary, "", "## Changes", ""] ++
        changes ++ ["", "## Risks", ""] ++ risks

    Enum.join(lines, "\n") <> "\n"
  end

  @doc "Encodes the notes as one JSON document with `sections`, `breaking`, `summary` and `findings`."
  @spec to_json(notes()) :: String.t()
  def to_json(notes) do
    JSON.encode!(Map.take(notes, [:sections, :breaking, :summary, :findings])) <> "\n"
  end

  @doc "Checks a notes Markdown text and returns findings."
  @spec check(String.t()) :: {:ok, [Rules.finding()]} | {:error, Error.t()}
  def check(text) when is_binary(text) do
    if byte_size(text) > Log.max_bytes() do
      {:error, Error.new(:input_too_large, "notes exceed #{Log.max_bytes()} bytes")}
    else
      lines = text |> String.split(~r/\R/) |> Enum.with_index(1)
      {:ok, check_lines(lines)}
    end
  end

  defp check_lines(lines) do
    bullets =
      for {l, n} <- lines, [_, body] <- [Regex.run(~r/^\s*[-*]\s+(.+)$/, l)], do: {"line #{n}", body}

    per_entry = Enum.flat_map(bullets, &bullet_findings/1)

    dups =
      bullets |> Rules.duplicates() |> Enum.map(&Rules.finding("SK064-R06", &1, "duplicate entry"))

    empty =
      Rules.flag(
        bullets == [],
        Rules.finding("SK064-R07", "line 1", "release notes are empty")
      )

    Rules.sort(per_entry ++ dups ++ empty ++ summary_findings(lines))
  end

  defp bullet_findings({ref, body}) do
    Rules.text_findings(ref, body, []) ++
      Rules.flag(
        Rules.breaking_without_action?(body),
        Rules.finding("SK064-R03", ref, "breaking change without a required action")
      )
  end

  defp summary_findings(lines) do
    heading = ~r/^[#]{1,6}\s*(?:executive\s+)?summary\b/i

    case Enum.find(lines, fn {l, _} -> Regex.match?(heading, l) end) do
      nil ->
        []

      {_, n} ->
        section =
          lines
          |> Enum.drop(n)
          |> Enum.take_while(fn {l, _} -> not Regex.match?(~r/^[#]{1,6}\s/, l) end)
          |> Enum.map_join(" ", &elem(&1, 0))

        Rules.flag(
          not Regex.match?(~r/impact/i, section),
          Rules.finding("SK064-R04", "line #{n}", "summary does not state the impact")
        )
    end
  end

  defp entry(c, tickets) do
    title = if c.ticket, do: Map.get(tickets, String.trim_leading(c.ticket, "#")), else: nil

    %{
      hash: c.hash,
      type: c.type,
      scope: c.scope,
      text: title || upcase_first(c.text),
      ticket: c.ticket,
      breaking: c.breaking,
      action: c.action
    }
  end

  defp upcase_first(text) do
    case String.next_grapheme(text) do
      {first, rest} -> String.upcase(first) <> rest
      nil -> ""
    end
  end

  defp category("feat"), do: :new
  defp category(type) when type in ["fix", "bugfix", "hotfix"], do: :fixed
  defp category(_), do: :improved

  defp sections(entries) do
    for {name, cat} <- [{"New", :new}, {"Improved", :improved}, {"Fixed", :fixed}],
        list = Enum.filter(entries, &(category(&1.type) == cat)),
        list != [] do
      %{
        name: name,
        entries: Enum.map(list, &Map.take(&1, [:hash, :text, :ticket, :breaking, :action, :scope]))
      }
    end
  end

  defp summary([], _), do: "No customer-facing changes."

  defp summary(sections, breaking) do
    counts = Map.new(sections, &{&1.name, length(&1.entries)})
    new = Map.get(counts, "New", 0)
    improved = Map.get(counts, "Improved", 0)
    fixed = Map.get(counts, "Fixed", 0)
    total = new + improved + fixed

    "#{total} #{pl(total, "change", "changes")}: #{new} new, #{improved} improved, #{fixed} fixed. " <>
      "Impact: customers get #{new} #{pl(new, "new capability", "new capabilities")}, " <>
      "#{improved} #{pl(improved, "improvement", "improvements")} and " <>
      "#{fixed} #{pl(fixed, "fix", "fixes")}; #{action_clause(length(breaking))}"
  end

  defp action_clause(0), do: "no customer action is required."
  defp action_clause(n), do: "#{n} #{pl(n, "change requires", "changes require")} customer action."

  defp pl(1, one, _), do: one
  defp pl(_, _, many), do: many

  defp findings(pairs, authors) do
    per_entry = Enum.flat_map(pairs, &pair_findings(&1, authors))

    dups =
      pairs
      |> Enum.map(fn {_, e} -> {e.hash, e.text} end)
      |> Rules.duplicates()
      |> Enum.map(&Rules.finding("SK064-R06", &1, "duplicate entry"))

    empty =
      Rules.flag(pairs == [], Rules.finding("SK064-R07", "notes", "release notes are empty"))

    Rules.sort(per_entry ++ dups ++ empty)
  end

  defp pair_findings({c, e}, authors) do
    Rules.text_findings(e.hash, e.text <> " " <> (e.action || ""), authors) ++
      Rules.flag(
        e.ticket == nil and Rules.word_count(c.text) < 3,
        Rules.finding("SK064-R02", e.hash, "commit has neither a ticket nor a description")
      ) ++
      Rules.flag(
        e.breaking and e.action == nil,
        Rules.finding("SK064-R03", e.hash, "breaking change without a required action")
      )
  end

  defp section_lines(sections) do
    Enum.flat_map(sections, fn s ->
      Enum.concat([["## #{s.name}", ""], Enum.map(s.entries, &entry_line/1), [""]])
    end)
  end

  defp entry_line(%{text: text, ticket: nil}), do: "- #{text}"
  defp entry_line(%{text: text, ticket: ticket}), do: "- #{text} (#{ticket})"

  defp breaking_section([]), do: []

  defp breaking_section(list) do
    Enum.concat([["## Breaking changes", ""], Enum.map(list, &breaking_line/1), [""]])
  end

  defp breaking_line(b) do
    action = String.trim_trailing(b.action || "not specified", ".")
    "- **Breaking:** #{String.trim_trailing(b.text, ".")}. Action required: #{action}."
  end
end
