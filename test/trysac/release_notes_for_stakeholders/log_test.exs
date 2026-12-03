defmodule Trysac.ReleaseNotesForStakeholders.LogTest do
  use ExUnit.Case, async: true

  alias Trysac.ReleaseNotesForStakeholders.Error
  alias Trysac.ReleaseNotesForStakeholders.Log

  test "parses a conventional subject with scope, bang and ticket" do
    {:ok, [c]} = Log.parse("a1|Ann|feat(ui)!: add themes #12")

    assert %{
             hash: "a1",
             author: "Ann",
             type: "feat",
             scope: "ui",
             breaking: true,
             ticket: "#12",
             text: "add themes",
             action: nil
           } = c
  end

  test "parses the action of a breaking change" do
    {:ok, [c]} = Log.parse("x|Ann|feat!: drop it ACTION: use the new one")
    assert c.text == "drop it"
    assert c.action == "use the new one"
  end

  test "detects BREAKING CHANGE in the subject" do
    {:ok, [c]} = Log.parse("x|Ann|fix: BREAKING CHANGE: rename field")
    assert c.breaking
    assert c.text == "rename field"
  end

  test "keeps non conventional subjects as type other" do
    {:ok, [c]} = Log.parse("x|Ann|Update the docs")
    assert c.type == "other"
    assert c.text == "Update the docs"
    refute c.breaking
  end

  test "detects tracker style tickets" do
    {:ok, [c]} = Log.parse("x|Ann|fix: stop crash PAY-7")
    assert c.ticket == "PAY-7"
  end

  test "ignores blank and comment lines" do
    {:ok, commits} = Log.parse("# note\n\na|b|fix: one two three\r\n")
    assert length(commits) == 1
  end

  test "rejects an empty log" do
    assert {:error, %Error{code: :empty_log}} = Log.parse("\n# only a comment\n")
  end

  test "rejects malformed lines" do
    assert {:error, %Error{code: :malformed_line}} = Log.parse("nopipes")
    assert {:error, %Error{code: :malformed_line}} = Log.parse("|b|fix: x")
    assert {:error, %Error{code: :malformed_line}} = Log.parse("a|b|  ")
  end

  test "rejects oversized input" do
    assert {:error, %Error{code: :input_too_large}} =
             Log.parse(String.duplicate("a", Log.max_bytes() + 1))

    lines = String.duplicate("a|b|fix: x\n", 50_001)
    assert {:error, %Error{code: :input_too_large}} = Log.parse(lines)

    assert {:error, %Error{code: :input_too_large}} =
             Log.parse_tickets(String.duplicate("a", Log.max_bytes() + 1))
  end

  test "parses tickets with header, hash ids and quotes" do
    csv = "id,title,description\n#5,\"Faster search\",x\nAB-1,Fix login\n"
    assert {:ok, %{"5" => "Faster search", "AB-1" => "Fix login"}} = Log.parse_tickets(csv)
  end

  test "parses an empty ticket file" do
    assert {:ok, %{}} = Log.parse_tickets("")
  end

  test "rejects malformed ticket rows" do
    assert {:error, %Error{code: :malformed_ticket}} = Log.parse_tickets("onlyone")
    assert {:error, %Error{code: :malformed_ticket}} = Log.parse_tickets("5,")
  end

  test "error messages are capped" do
    assert String.length(Error.new(:x, String.duplicate("a", 500)).message) == 200
  end
end
