defmodule Mix.Tasks.AutopublishAiPhxServerTest do
  use ExUnit.Case, async: false

  alias Mix.Tasks.AutopublishAiPhxServer

  defmodule PortCleanerStub do
    def kill_default_ports! do
      send(self(), :kill_default_ports)
      :ok
    end
  end

  defmodule RunTaskStub do
    def run(args) do
      send(self(), {:run, args})
      :ok
    end
  end

  setup do
    original_runner = Application.get_env(:autopublish_ai, :phx_server_runner)
    original_port_cleaner = Application.get_env(:autopublish_ai, :phx_server_port_cleaner)
    original_iex_running = Application.get_env(:autopublish_ai, :phx_server_iex_running)
    original_browser_open = Application.get_env(:phoenix, :browser_open)
    original_serve_endpoints = Application.get_env(:phoenix, :serve_endpoints)

    Application.put_env(:autopublish_ai, :phx_server_runner, RunTaskStub)
    Application.put_env(:autopublish_ai, :phx_server_port_cleaner, PortCleanerStub)

    on_exit(fn ->
      restore_env(:autopublish_ai, :phx_server_runner, original_runner)
      restore_env(:autopublish_ai, :phx_server_port_cleaner, original_port_cleaner)
      restore_env(:autopublish_ai, :phx_server_iex_running, original_iex_running)
      restore_env(:phoenix, :browser_open, original_browser_open)
      restore_env(:phoenix, :serve_endpoints, original_serve_endpoints)
    end)

    :ok
  end

  test "run/1 opens the browser, clears ports, and appends --no-halt when IEx is not running" do
    Application.put_env(:autopublish_ai, :phx_server_iex_running, false)

    assert :ok = AutopublishAiPhxServer.run(["--open", "--no-compile", "mix"])

    assert_received :kill_default_ports
    assert_received {:run, ["--no-compile", "mix", "--no-halt"]}
    assert Application.get_env(:phoenix, :browser_open) == true
    assert Application.get_env(:phoenix, :serve_endpoints) == true
  end

  test "run/1 leaves args alone when IEx is already running" do
    Application.put_env(:autopublish_ai, :phx_server_iex_running, true)

    assert :ok = AutopublishAiPhxServer.run(["--no-compile", "mix"])

    assert_received :kill_default_ports
    assert_received {:run, ["--no-compile", "mix"]}
    refute Application.get_env(:phoenix, :browser_open)
    assert Application.get_env(:phoenix, :serve_endpoints) == true
  end

  defp restore_env(app, key, nil) do
    Application.delete_env(app, key)
  end

  defp restore_env(app, key, value) do
    Application.put_env(app, key, value)
  end
end
