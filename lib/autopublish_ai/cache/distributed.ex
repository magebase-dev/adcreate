defmodule AutopublishAi.Cache.Distributed do
  @moduledoc "Partitioned Nebulex cache for cross-node hot keys and counters."

  use Nebulex.Cache,
    otp_app: :autopublish_ai,
    adapter: Nebulex.Adapters.Partitioned

  @spec cache_name() :: module()
  def cache_name, do: __MODULE__

  @spec cache_backend() :: module()
  def cache_backend, do: Nebulex.Adapters.Partitioned

  @spec otp_app() :: atom()
  def otp_app, do: :autopublish_ai

  @spec partitioned?() :: boolean()
  def partitioned?, do: true
end
