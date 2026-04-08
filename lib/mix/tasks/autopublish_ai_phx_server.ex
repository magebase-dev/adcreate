defmodule Mix.Tasks.AutopublishAiPhxServer do
  use Mix.Task

  @shortdoc "Starts applications and their servers"

  @moduledoc """
  Starts the application by configuring all endpoints servers to run.

  Note: to start the endpoint without using this mix task you must set
  `server: true` in your `Phoenix.Endpoint` configuration.

  Before booting, this project-specific task clears stale listeners on the
  local development ports used by Phoenix, Vite, and the help center proxy.

  ## Command line options

    * `--open` - open browser window for each started endpoint

  Furthermore, this task accepts the same command-line options as
  `mix run`.

  For example, to run the server without recompiling:

      $ mix phx.server --no-compile

  The `--no-halt` flag is automatically added.

  Note that the `--no-deps-check` flag cannot be used this way,
  because Mix needs to check dependencies to find the server task.
  """

  @impl true
  def run(args) do
    port_cleaner_module().kill_default_ports!()
    Application.put_env(:phoenix, :serve_endpoints, true, persistent: true)
    run_task_module().run(open_args(args) ++ run_args())
  end

  @spec iex_running?() :: boolean()
  defp iex_running? do
    case Application.get_env(:autopublish_ai, :phx_server_iex_running) do
      nil -> Code.ensure_loaded?(IEx) and IEx.started?()
      value -> value
    end
  end

  defp open_args(args) do
    if "--open" in args do
      Application.put_env(:phoenix, :browser_open, true)
      args -- ["--open"]
    else
      args
    end
  end

  defp run_args do
    if iex_running?(), do: [], else: ["--no-halt"]
  end

  @spec port_cleaner_module() :: module()
  defp port_cleaner_module do
    Application.get_env(:autopublish_ai, :phx_server_port_cleaner, AutopublishAi.Dev.PortCleaner)
  end

  @spec run_task_module() :: module()
  defp run_task_module do
    Application.get_env(:autopublish_ai, :phx_server_runner, Mix.Tasks.Run)
  end
end
