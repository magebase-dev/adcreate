defmodule AutopublishAiWeb.Telemetry do
  @moduledoc false

  use Supervisor
  import Telemetry.Metrics

  @spec start_link(term()) :: Supervisor.on_start()
  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  @spec init(term()) :: {:ok, {Supervisor.sup_flags(), [Supervisor.child_spec()]}}
  def init(_arg) do
    children = [
      {:telemetry_poller, measurements: periodic_measurements(), period: 10_000}
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end

  @spec metrics() :: [Telemetry.Metrics.t()]
  def metrics do
    [
      summary("phoenix.endpoint.stop.duration", unit: {:native, :millisecond}),
      summary("phoenix.router_dispatch.stop.duration", unit: {:native, :millisecond}),
      summary("autopublish_ai.repo.query.total_time", unit: {:native, :millisecond}),
      counter("autopublish_ai.cache.operation.count",
        tags: [:layer, :bucket, :outcome, :key_space]
      ),
      last_value("autopublish_ai.cache.stats.hits", tags: [:layer, :bucket]),
      last_value("autopublish_ai.cache.stats.misses", tags: [:layer, :bucket]),
      last_value("autopublish_ai.cache.stats.writes", tags: [:layer, :bucket]),
      last_value("autopublish_ai.cache.stats.evictions", tags: [:layer, :bucket]),
      last_value("autopublish_ai.cache.stats.expirations", tags: [:layer, :bucket]),
      last_value("autopublish_ai.cache.stats.size", tags: [:layer, :bucket]),
      summary("vm.memory.total", unit: {:byte, :kilobyte})
    ]
  end

  @spec periodic_measurements() :: [module() | {module(), atom(), [term()]}]
  defp periodic_measurements do
    [{AutopublishAi.Cache, :emit_stats, []}]
  end
end
