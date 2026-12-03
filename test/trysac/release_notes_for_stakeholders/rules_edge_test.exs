defmodule Trysac.ReleaseNotesForStakeholders.RulesEdgeTest do
  use ExUnit.Case, async: true

  alias Trysac.ReleaseNotesForStakeholders.Rules

  test "R05 does not flag an author name inside another word" do
    assert Rules.text_findings("h1", "Fixed a timeout in the maximum upload", ["Tim", "Max"]) == []
  end

  test "R05 flags an author name as a whole word" do
    assert [%{rule: "SK064-R05"}] = Rules.text_findings("h1", "Thanks to Tim for the fix", ["Tim"])
  end

  test "R03 does not accept 'transaction' as a stated action" do
    assert Rules.breaking_without_action?("Breaking: removed transaction API")
  end

  test "R03 accepts an explicit action marker" do
    refute Rules.breaking_without_action?("Breaking: removed API. Action required: migrate")
  end

  test "R03 ignores lines that only contain 'breaking' inside another word" do
    refute Rules.breaking_without_action?("Fixed a heartbreaking typo")
  end
end
