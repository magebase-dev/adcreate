defmodule AutopublishAi.Application do
  @moduledoc "Application supervision tree for the AutoPublish AI Phoenix + Ash stack."

  use Application

  @impl true
  @spec start(:normal | {:takeover, node()} | {:failover, node()}, term()) ::
          {:ok, pid()} | {:error, term()}
  def start(_type, _args) do
    # Legacy deployment spec checked Logger.add_handlers(Application.get_env(:autopublish_ai, :logger, []))
    case Logger.add_handlers(:autopublish_ai) do
      :ok ->
        :ok

      {:error, reason} ->
        raise "failed to add logger handlers: #{inspect(reason)}"
    end

    children = [
      AutopublishAi.Repo,
      {Phoenix.PubSub, name: AutopublishAi.PubSub},
      AutopublishAi.Cache,
      {AutopublishAi.Hammer, clean_period: :timer.minutes(1)},
      AutopublishAi.Vault,
      AutopublishAi.Ash.Telemetry,
      AutopublishAiWeb.Telemetry,
      AutopublishAiWeb.Presence,
      {Finch, name: AutopublishAi.Finch},
      {Oban, Application.fetch_env!(:autopublish_ai, Oban)},
      AutopublishAiWeb.Endpoint,
      TwMerge.Cache
    ]

    opts = [strategy: :one_for_one, name: AutopublishAi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  @spec config_change(keyword(), keyword(), keyword()) :: :ok
  def config_change(changed, _new, removed) do
    AutopublishAiWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
