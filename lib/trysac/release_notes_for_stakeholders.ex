defmodule Trysac.ReleaseNotesForStakeholders do
  @moduledoc """
  Turn a git log and ticket export into customer-facing release notes and an executive summary, grouped by impact with plain language and flagged breaking changes. File-only

  The entry point of the library: its public modules live under `Trysac.ReleaseNotesForStakeholders`.
  """

  @doc """
  The library's version, read from the application specification (the release manager sets it in `mix.exs`).
  """
  @spec version() :: String.t()
  def version do
    :trysac_release_notes_for_stakeholders |> Application.spec(:vsn) |> to_string()
  end
end
