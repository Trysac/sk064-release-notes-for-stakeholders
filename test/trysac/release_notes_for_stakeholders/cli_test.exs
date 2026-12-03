defmodule Trysac.ReleaseNotesForStakeholders.CLITest do
  use ExUnit.Case, async: true

  alias Trysac.ReleaseNotesForStakeholders.CLI

  defp fixture(name), do: Path.expand("../../fixtures/#{name}", __DIR__)

  test "build writes customer notes and exits 0 without findings" do
    {0, out, err} = CLI.run(["build", fixture("mixed-log.txt"), "--tickets", fixture("tickets.csv")])
    assert err == ""
    assert out =~ "## Breaking changes"
    assert out =~ "- Retries no longer create duplicate invoices (PAY-7)"
  end

  test "build with the exec audience" do
    {0, out, _} = CLI.run(["build", fixture("mixed-log.txt"), "--audience", "exec"])
    assert out =~ "# Executive summary"
  end

  test "build as json" do
    {0, out, _} = CLI.run(["build", fixture("mixed-log.txt"), "--format", "json"])
    decoded = JSON.decode!(out)
    assert Map.keys(decoded) == ["breaking", "findings", "sections", "summary"]
  end

  test "output is byte identical across 2 runs" do
    args = ["build", fixture("mixed-log.txt"), "--tickets", fixture("tickets.csv")]
    assert CLI.run(args) == CLI.run(args)
  end

  @tag :tmp_dir
  test "build exits 1 with findings listed on stderr", %{tmp_dir: dir} do
    path = Path.join(dir, "log.txt")
    File.write!(path, "g1|Eve|feat!: drop support for the legacy login page\n")
    {1, _, err} = CLI.run(["build", path])
    assert err =~ "g1: SK064-R03"
    {1, json, ""} = CLI.run(["build", path, "--format", "json"])
    assert json =~ "SK064-R03"
  end

  @tag :tmp_dir
  test "empty log is a usage error", %{tmp_dir: dir} do
    path = Path.join(dir, "log.txt")
    File.write!(path, "")
    assert {2, "", err} = CLI.run(["build", path])
    assert err =~ "empty_log"
  end

  @tag :tmp_dir
  test "bad ticket file and unreadable inputs exit 2", %{tmp_dir: dir} do
    bad = Path.join(dir, "t.csv")
    File.write!(bad, "onlyone")
    assert {2, "", _} = CLI.run(["build", fixture("mixed-log.txt"), "--tickets", bad])
    assert {2, "", err} = CLI.run(["build", Path.join(dir, "missing.txt")])
    assert err =~ "file_error"
    assert {2, "", _} = CLI.run(["build", dir])
  end

  @tag :tmp_dir
  test "oversized files exit 2", %{tmp_dir: dir} do
    path = Path.join(dir, "big.txt")
    File.write!(path, String.duplicate("a", 5_000_001))
    assert {2, "", err} = CLI.run(["check", path])
    assert err =~ "input_too_large"
  end

  test "check exits 0 on clean notes and 1 on bad notes" do
    assert {0, "No findings.\n", ""} = CLI.run(["check", fixture("notes-good.md")])
    {1, out, _} = CLI.run(["check", fixture("notes-bad.md")])
    assert out =~ "- line 8: SK064-R01"
    {1, json, _} = CLI.run(["check", fixture("notes-bad.md"), "--format", "json"])
    assert JSON.decode!(json)["findings"] |> length() == 6
  end

  test "check on a missing file exits 2" do
    assert {2, "", _} = CLI.run(["check", "no-such-notes.md"])
  end

  test "rules lists every rule" do
    {0, md, _} = CLI.run(["rules"])
    assert md =~ "- SK064-R07: Release notes are empty"
    {0, json, _} = CLI.run(["rules", "--format", "json"])
    assert length(JSON.decode!(json)["rules"]) == 7
  end

  test "usage errors exit 2" do
    assert {2, "", _} = CLI.run([])
    assert {2, "", _} = CLI.run(["frobnicate"])
    assert {2, "", _} = CLI.run(["rules", "--bogus"])
    assert {2, "", err} = CLI.run(["rules", "--format", "xml"])
    assert err =~ "--format"
    assert {2, "", _} = CLI.run(["build", fixture("mixed-log.txt"), "--audience", "all"])
  end
end
