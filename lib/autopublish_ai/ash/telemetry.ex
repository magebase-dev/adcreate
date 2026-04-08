defmodule AutopublishAi.Ash.Telemetry do
  @moduledoc "Attaches Ash telemetry handlers for monitoring and lightweight tracing metadata."

  use GenServer

  require Logger

  @handler_id "autopublish-ai-ash-telemetry"

  @events [
    [:ash, :content, :create, :stop],
    [:ash, :content, :read, :stop],
    [:ash, :content, :update, :stop],
    [:ash, :content, :destroy, :stop],
    [:ash, :content, :action, :stop],
    [:ash, :before_action, :stop],
    [:ash, :after_action, :stop],
    [:ash, :change, :stop],
    [:ash, :preparation, :stop]
  ]

  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, %{}, Keyword.put_new(opts, :name, __MODULE__))
  end

  @impl true
  @spec init(map()) :: {:ok, map()}
  def init(state) do
    :ok = :telemetry.attach_many(@handler_id, @events, &__MODULE__.handle_event/4, nil)
    {:ok, state}
  end

  @impl true
  @spec terminate(term(), map()) :: :ok
  def terminate(_reason, _state) do
    :telemetry.detach(@handler_id)
    :ok
  end

  @spec handle_event([atom()], map(), map(), term()) :: :ok
  def handle_event(event_name, measurements, metadata, _config) do
    duration_native = Map.get(measurements, :duration, 0)
    duration_ms = System.convert_time_unit(duration_native, :native, :millisecond)

    :telemetry.execute(
      [:autopublish_ai, :ash, :event],
      %{duration_ms: duration_ms},
      %{
        event: event_name,
        resource: metadata[:resource_short_name],
        action: metadata[:action]
      }
    )

    if duration_ms > 5_000 do
      Logger.warning(
        "slow_ash_event event=#{inspect(event_name)} duration_ms=#{duration_ms} action=#{inspect(metadata[:action])}"
      )
    end

    :ok
  end
end
