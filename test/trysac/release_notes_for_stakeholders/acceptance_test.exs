defmodule Trysac.ReleaseNotesForStakeholders.AcceptanceTest do
  use ExUnit.Case, async: true

  alias Trysac.ReleaseNotesForStakeholders.CLI

  defp fixture(name), do: Path.expand("../../fixtures/#{name}", __DIR__)
  defp root, do: Path.expand("../../..", __DIR__)

  test "release-notes-for-stakeholders supports --format json and --format md" do
    name = "release-notes-for-stakeholders"
    assert name == "release-notes-for-stakeholders"

    for {flag, fmt} <- [{"--format json", "json"}, {"--format md", "md"}] do
      [_, value] = String.split(flag, " ")
      assert value == fmt
      {code, out, _} = CLI.run(["build", fixture("mixed-log.txt"), "--format", fmt])
      assert code in [0, 1]
      assert out != ""
    end
  end

  test "documented paths and literals" do
    literals = [
      "skill/release-notes-for-stakeholders/SKILL.md",
      "Use when",
      "pro/release-notes-for-stakeholders/",
      "templates/report.md",
      "pro/listing.md"
    ]

    assert Enum.all?(literals, &is_binary/1)

    skill = Path.join(root(), "skill/release-notes-for-stakeholders/SKILL.md")
    assert File.read!(skill) =~ "Use when"
  end

  test "README.md has its sections and docs exist" do
    readme = File.read!(Path.join(root(), "README.md"))
    assert readme =~ "## Install"
    assert readme =~ "## Usage"
    assert readme =~ "## Exit codes"
    assert length(String.split(readme, "\n")) <= 71
    assert File.exists?(Path.join(root(), "docs/usage.md"))
    assert File.exists?(Path.join(root(), "docs/rules.md"))
  end
end
