defmodule Trysac.ReleaseNotesForStakeholders.Error do
  @moduledoc "Base error of the library. The `code` is a stable machine-readable atom."

  defexception [:code, :message]

  @type t :: %__MODULE__{code: atom(), message: String.t()}

  @doc "Builds an error; the message is capped at 200 characters."
  @spec new(atom(), String.t()) :: t()
  def new(code, message) when is_atom(code) and is_binary(message) do
    %__MODULE__{code: code, message: String.slice(message, 0, 200)}
  end
end
