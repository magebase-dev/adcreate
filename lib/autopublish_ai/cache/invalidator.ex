defmodule AutopublishAi.Cache.Invalidator do
  @moduledoc false

  use GenServer

  @spec start_link(term()) :: GenServer.on_start()
  def start_link(arg) do
    GenServer.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  @spec init(term()) :: {:ok, map()}
  def init(_arg) do
    :ok = Phoenix.PubSub.subscribe(AutopublishAi.PubSub, AutopublishAi.Cache.topic())
    {:ok, %{}}
  end

  @impl true
  @spec handle_info(term(), map()) :: {:noreply, map()}
  def handle_info({:cache_invalidate, scope}, state) do
    :ok = AutopublishAi.Cache.handle_remote_invalidation(scope)
    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}
end
