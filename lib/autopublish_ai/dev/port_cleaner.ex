defmodule AutopublishAi.Dev.PortCleaner do
  @moduledoc false

  @default_ports [4000, 4100, 5173]
  @port_release_poll_interval_ms 50
  @port_release_poll_attempts 20

  @spec kill_default_ports!() :: :ok
  def kill_default_ports! do
    kill_ports!(@default_ports)
  end

  @spec kill_ports!([pos_integer()]) :: :ok
  def kill_ports!(ports) when is_list(ports) do
    kill_ports!(ports, &System.cmd/3)
  end

  @spec kill_ports!(
          [
            pos_integer()
          ],
          (String.t(), [String.t()], keyword() -> {String.t(), non_neg_integer()})
        ) :: :ok
  def kill_ports!(ports, cmd_fun) when is_list(ports) and is_function(cmd_fun, 3) do
    ports
    |> Enum.uniq()
    |> Enum.each(fn port ->
      kill_port!(port, cmd_fun)
      wait_for_port_release!(port, cmd_fun, @port_release_poll_attempts)
    end)

    :ok
  end

  @spec kill_port!(
          pos_integer(),
          (String.t(), [String.t()], keyword() -> {String.t(), non_neg_integer()})
        ) :: :ok
  defp kill_port!(port, cmd_fun) do
    case inspect_port!(port, cmd_fun) do
      :clear ->
        :ok

      {:listeners, pids} ->
        Enum.each(pids, &kill_pid!(port, &1, cmd_fun))
    end
  end

  @spec inspect_port!(
          pos_integer(),
          (String.t(), [String.t()], keyword() -> {String.t(), non_neg_integer()})
        ) :: :clear | {:listeners, [String.t()]}
  defp inspect_port!(port, cmd_fun) do
    case cmd_fun.("lsof", ["-tiTCP:#{port}", "-sTCP:LISTEN", "-n", "-P"], stderr_to_stdout: true) do
      {"", 1} ->
        :clear

      {output, 0} ->
        case output |> String.split() |> Enum.uniq() do
          [] ->
            :clear

          pids ->
            {:listeners, pids}
        end

      {output, status} ->
        raise "failed to inspect TCP port #{port}: exit status #{status}, output #{inspect(String.trim(output))}"
    end
  end

  @spec wait_for_port_release!(
          pos_integer(),
          (String.t(), [String.t()], keyword() -> {String.t(), non_neg_integer()}),
          non_neg_integer()
        ) :: :ok
  defp wait_for_port_release!(port, cmd_fun, attempts_remaining) do
    case inspect_port!(port, cmd_fun) do
      :clear ->
        :ok

      {:listeners, _pids} when attempts_remaining > 0 ->
        Process.sleep(@port_release_poll_interval_ms)
        wait_for_port_release!(port, cmd_fun, attempts_remaining - 1)

      {:listeners, pids} ->
        raise "TCP port #{port} is still in use after waiting for release: #{Enum.join(pids, ", ")}"
    end
  end

  @spec kill_pid!(
          pos_integer(),
          String.t(),
          (String.t(), [String.t()], keyword() -> {String.t(), non_neg_integer()})
        ) :: :ok
  defp kill_pid!(port, pid, cmd_fun) do
    case cmd_fun.("kill", ["-9", pid], []) do
      {_, 0} ->
        :ok

      {output, status} ->
        raise "failed to kill pid #{pid} listening on TCP port #{port}: exit status #{status}, output #{inspect(String.trim(output))}"
    end
  end
end
