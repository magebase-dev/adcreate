defmodule AutopublishAi do
  @moduledoc "Top-level namespace helpers for AutoPublish AI."

  @typedoc "Simple success or error return tuple."
  @type result(value) :: {:ok, value} | {:error, term()}

  @spec app_name() :: String.t()
  def app_name, do: "AutoPublish AI"
end
