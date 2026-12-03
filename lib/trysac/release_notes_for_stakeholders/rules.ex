defmodule Trysac.ReleaseNotesForStakeholders.Rules do
  @moduledoc """
  Rule catalog (SK064-R01 to SK064-R07) and the text heuristics shared by build and check.
  """

  @jargon ~w(refactor refactoring regex mutex npe orm dto linter lint monorepo deadlock middleware
             deserialize serializer rebase cherry-pick) ++ ["null pointer", "race condition"]

  @catalog [
    {"SK064-R01", "Entry uses internal jargon"},
    {"SK064-R02", "Commit has neither a ticket nor a description"},
    {"SK064-R03", "Breaking change without a required action"},
    {"SK064-R04", "Summary without impact"},
    {"SK064-R05", "Person names in customer notes"},
    {"SK064-R06", "Duplicate entry"},
    {"SK064-R07", "Release notes are empty"}
  ]

  @type finding :: %{rule: String.t(), ref: String.t(), message: String.t()}

  @doc "Returns the rule catalog as a list of maps with `id` and `title`."
  @spec catalog() :: [%{id: String.t(), title: String.t()}]
  def catalog, do: Enum.map(@catalog, fn {id, title} -> %{id: id, title: title} end)

  @doc "Builds a finding."
  @spec finding(String.t(), String.t(), String.t()) :: finding()
  def finding(rule, ref, message), do: %{rule: rule, ref: ref, message: message}

  @doc "Returns `[finding]` when the condition is true, otherwise an empty list."
  @spec flag(boolean(), finding()) :: [finding()]
  def flag(true, finding), do: [finding]
  def flag(false, _), do: []

  @doc "Sorts findings by rule id; the sort is stable so the input order is kept inside a rule."
  @spec sort([finding()]) :: [finding()]
  def sort(findings), do: Enum.sort_by(findings, & &1.rule)

  @doc "Returns the sorted internal jargon terms found in the text."
  @spec jargon_terms(String.t()) :: [String.t()]
  def jargon_terms(text) do
    alt = Enum.map_join(@jargon, "|", &Regex.escape/1)

    ("\\b(?:" <> alt <> ")\\b")
    |> Regex.compile!("i")
    |> Regex.scan(text)
    |> Enum.map(fn [m | _] -> String.downcase(m) end)
    |> Enum.uniq()
    |> Enum.sort()
  end

  @doc "Returns person mentions (handles and credit phrases) found in the text."
  @spec person_mentions(String.t()) :: [String.t()]
  def person_mentions(text) do
    handles = Regex.scan(~r/(?<![\w.])@[A-Za-z][\w-]*/, text)

    credit =
      Regex.scan(
        ~r/\b(?i:thanks to|cc|reported by|fixed by|authored by)\s+[A-Z][a-z]+(?:\s+[A-Z][a-z]+)?/,
        text
      )

    by_name = Regex.scan(~r/\bby\s+[A-Z][a-z]+\s+[A-Z][a-z]+/, text)

    (handles ++ credit ++ by_name) |> Enum.map(&hd/1) |> Enum.uniq()
  end

  @doc "Counts the whitespace separated words of a text."
  @spec word_count(String.t()) :: non_neg_integer()
  def word_count(text), do: text |> String.split() |> length()

  @doc "Findings R01 and R05 for one entry text; `authors` are names known from the log."
  @spec text_findings(String.t(), String.t(), [String.t()]) :: [finding()]
  def text_findings(ref, text, authors) do
    terms = jargon_terms(text)
    names = Enum.uniq(person_mentions(text) ++ author_hits(text, authors))

    flag(terms != [], finding("SK064-R01", ref, "internal jargon: " <> Enum.join(terms, ", "))) ++
      flag(
        names != [],
        finding("SK064-R05", ref, "person name in customer notes: " <> Enum.join(names, ", "))
      )
  end

  @doc "True when a line mentions a breaking change but no action."
  @spec breaking_without_action?(String.t()) :: boolean()
  def breaking_without_action?(text) do
    Regex.match?(~r/\bbreaking\b/i, text) and not Regex.match?(~r/\baction( required)?:/i, text)
  end

  @doc "Returns the refs of entries whose normalized text repeats an earlier one."
  @spec duplicates([{String.t(), String.t()}]) :: [String.t()]
  def duplicates(pairs) do
    {_, dups} =
      Enum.reduce(pairs, {MapSet.new(), []}, fn {ref, text}, {seen, acc} ->
        key = normalize(text)

        if key != "" and MapSet.member?(seen, key),
          do: {seen, [ref | acc]},
          else: {MapSet.put(seen, key), acc}
      end)

    Enum.reverse(dups)
  end

  defp normalize(text) do
    text |> String.downcase() |> String.replace(~r/[^\p{L}\p{N}]+/u, " ") |> String.trim()
  end

  defp author_hits(text, authors) do
    Enum.filter(authors, fn a ->
      String.length(a) >= 3 and
        Regex.match?(~r/(?<![\p{L}\p{N}])#{Regex.escape(a)}(?![\p{L}\p{N}])/iu, text)
    end)
  end
end
