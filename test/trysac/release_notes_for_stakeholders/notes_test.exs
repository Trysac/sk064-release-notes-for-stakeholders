defmodule Trysac.ReleaseNotesForStakeholders.NotesTest do
  use ExUnit.Case, async: true

  alias Trysac.ReleaseNotesForStakeholders.Error
  alias Trysac.ReleaseNotesForStakeholders.Log
  alias Trysac.ReleaseNotesForStakeholders.Notes
  alias Trysac.ReleaseNotesForStakeholders.Rules

  defp build(log, tickets \\ %{}) do
    {:ok, commits} = Log.parse(log)
    Notes.build(commits, tickets)
  end

  defp rules(notes), do: Enum.map(notes.findings, & &1.rule)

  defp mixed do
    log = File.read!(Path.expand("../../fixtures/mixed-log.txt", __DIR__))
    csv = File.read!(Path.expand("../../fixtures/tickets.csv", __DIR__))
    {:ok, tickets} = Log.parse_tickets(csv)
    build(log, tickets)
  end

  test "groups a mixed log and links tickets" do
    notes = mixed()
    assert Enum.map(notes.sections, & &1.name) == ["New", "Improved", "Fixed"]
    assert [%{text: "Export reports as CSV", ticket: "#101"}, _] = hd(notes.sections).entries
    assert [%{action: "switch to the v2 export API before March"}] = notes.breaking
    assert notes.findings == []
    assert notes.summary =~ "4 changes: 2 new, 1 improved, 1 fixed."
  end

  test "does not invent changes: internal commits are left out" do
    notes = mixed()
    texts = notes.sections |> Enum.flat_map(& &1.entries) |> Enum.map(& &1.text)
    refute Enum.any?(texts, &(&1 =~ "linter"))
  end

  test "R01 positive and negative" do
    assert "SK064-R01" in rules(build("f1|Dan|refactor: rewrite the ORM layer with a mutex #55"))
    refute "SK064-R01" in rules(build("f1|Dan|feat: add dark mode to settings #56"))
  end

  test "R02 positive and negative" do
    assert "SK064-R02" in rules(build("i1|Ivy|fix: tweak"))
    refute "SK064-R02" in rules(build("i1|Ivy|fix: tweak #9"))
    refute "SK064-R02" in rules(build("i1|Ivy|fix: correct the invoice total"))
  end

  test "R03 positive and negative" do
    assert "SK064-R03" in rules(build("g1|Eve|feat!: drop support for the legacy login page"))
    refute "SK064-R03" in rules(build("g1|Eve|feat!: drop the legacy login page ACTION: use single sign-on"))
  end

  test "R05 positive and negative" do
    assert "SK064-R05" in rules(build("h1|Frank|fix: handle empty carts thanks to Grace Hopper #3"))
    assert "SK064-R05" in rules(build("h2|Frank Miller|fix: Frank Miller fixed totals #4"))
    refute "SK064-R05" in rules(build("h3|Frank|fix: handle empty carts #3"))
  end

  test "R06 positive and negative" do
    dup = build("a1|A|fix: correct the invoice total\nb2|B|fix: correct the invoice total")
    assert [%{rule: "SK064-R06", ref: "b2"}] = dup.findings
    other = build("a1|A|fix: correct the invoice total\nb2|B|fix: correct the tax total")
    refute "SK064-R06" in rules(other)
  end

  test "R07 positive and negative" do
    empty = build("a|b|chore: bump linter")
    assert "SK064-R07" in rules(empty)
    assert empty.summary == "No customer-facing changes."
    refute "SK064-R07" in rules(mixed())
  end

  test "a breaking internal commit is kept" do
    notes = build("a|b|chore!: drop old config ACTION: migrate the config")
    assert [%{action: "migrate the config"}] = notes.breaking
  end

  test "renders customer and executive versions with the same facts" do
    notes = mixed()
    customer = Notes.render(notes, :customer)
    exec = Notes.render(notes, :exec)
    assert customer =~ "- Export reports as CSV (#101)"
    assert customer =~ "Action required: switch to the v2 export API before March."
    assert exec =~ "- New: 2"
    assert exec =~ "Action required: switch to the v2 export API before March."
    assert customer =~ notes.summary and exec =~ notes.summary
  end

  test "renders empty and unspecified actions" do
    empty = build("a|b|chore: bump linter")
    assert Notes.render(empty, :exec) =~ "- None."
    assert Notes.render(empty, :exec) =~ "No incompatible changes."
    open = build("g1|Eve|feat!: drop support for the legacy login page")
    assert Notes.render(open, :customer) =~ "Action required: not specified."
    assert open.summary =~ "1 change requires customer action."
  end

  test "builds are deterministic" do
    assert Notes.to_json(mixed()) == Notes.to_json(mixed())
    assert %{"summary" => _, "sections" => [_ | _]} = JSON.decode!(Notes.to_json(mixed()))
  end

  describe "check/1" do
    test "clean notes have no findings" do
      text = File.read!(Path.expand("../../fixtures/notes-good.md", __DIR__))
      assert {:ok, []} = Notes.check(text)
    end

    test "bad notes trigger R01, R03, R04, R05 and R06" do
      text = File.read!(Path.expand("../../fixtures/notes-bad.md", __DIR__))
      {:ok, findings} = Notes.check(text)

      assert Enum.map(findings, & &1.rule) ==
               ["SK064-R01", "SK064-R01", "SK064-R03", "SK064-R04", "SK064-R05", "SK064-R06"]
    end

    test "empty notes trigger R07" do
      assert {:ok, [%{rule: "SK064-R07"}]} = Notes.check("# Release notes\n")
    end

    test "a summary with impact passes R04" do
      assert {:ok, []} = Notes.check("## Summary\n\nImpact: faster pages.\n\n- Faster pages\n")
    end

    test "oversized notes are rejected" do
      assert {:error, %Error{code: :input_too_large}} =
               Notes.check(String.duplicate("a", Log.max_bytes() + 1))
    end
  end

  describe "Rules" do
    test "adversarial neighbours of jargon and names" do
      assert Rules.jargon_terms("Reformat and ORMs") == []
      assert Rules.jargon_terms("A Race Condition, a regex.") == ["race condition", "regex"]
      assert Rules.person_mentions("ask @alice-b today") == ["@alice-b"]
      assert Rules.person_mentions("mail a@b.com") == []
      assert Rules.person_mentions("sorted by name") == []
    end

    test "catalog lists the seven rules" do
      assert length(Rules.catalog()) == 7
    end
  end
end
