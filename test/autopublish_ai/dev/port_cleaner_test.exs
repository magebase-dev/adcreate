defmodule AutopublishAi.Dev.PortCleanerTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Dev.PortCleaner

  test "kills every listener returned by lsof" do
    parent = self()

    cmd_fun = fn
      "lsof", ["-tiTCP:4000", "-sTCP:LISTEN", "-n", "-P"], [stderr_to_stdout: true] ->
        count = Process.get(:port_4000_lsof_count, 0)
        Process.put(:port_4000_lsof_count, count + 1)
        send(parent, {:lsof, 4000, count})

        case count do
          0 -> {"123\n456\n", 0}
          _ -> {"", 1}
        end

      "lsof", ["-tiTCP:4100", "-sTCP:LISTEN", "-n", "-P"], [stderr_to_stdout: true] ->
        send(parent, {:lsof, 4100, 0})
        {"", 1}

      "lsof", ["-tiTCP:5173", "-sTCP:LISTEN", "-n", "-P"], [stderr_to_stdout: true] ->
        count = Process.get(:port_5173_lsof_count, 0)
        Process.put(:port_5173_lsof_count, count + 1)
        send(parent, {:lsof, 5173, count})

        case count do
          0 -> {"789\n", 0}
          _ -> {"", 1}
        end

      "kill", ["-9", pid], [] ->
        send(parent, {:kill, pid})
        {"", 0}
    end

    assert :ok = PortCleaner.kill_ports!([4000, 4100, 5173], cmd_fun)

    assert_received {:lsof, 4000, 0}
    assert_received {:kill, "123"}
    assert_received {:kill, "456"}
    assert_received {:lsof, 4000, 1}
    assert_received {:lsof, 4100, 0}
    assert_received {:lsof, 5173, 0}
    assert_received {:kill, "789"}
    assert_received {:lsof, 5173, 1}
  end

  test "waits for a killed listener to release the port before returning" do
    parent = self()

    cmd_fun = fn
      "lsof", ["-tiTCP:4100", "-sTCP:LISTEN", "-n", "-P"], [stderr_to_stdout: true] ->
        call_index = Process.get(:port_4100_lsof_count, 0)
        Process.put(:port_4100_lsof_count, call_index + 1)
        send(parent, {:lsof, call_index})

        case call_index do
          0 -> {"123\n", 0}
          1 -> {"123\n", 0}
          _ -> {"", 1}
        end

      "kill", ["-9", "123"], [] ->
        send(parent, :kill)
        {"", 0}
    end

    assert :ok = PortCleaner.kill_ports!([4100], cmd_fun)

    assert_received {:lsof, 0}
    assert_received :kill
    assert_received {:lsof, 1}
    assert_received {:lsof, 2}
  end

  test "raises when a port never becomes free after retries" do
    parent = self()

    cmd_fun = fn
      "lsof", ["-tiTCP:4100", "-sTCP:LISTEN", "-n", "-P"], [stderr_to_stdout: true] ->
        send(parent, :lsof)
        {"123\n", 0}

      "kill", ["-9", "123"], [] ->
        send(parent, :kill)
        {"", 0}
    end

    assert_raise RuntimeError, ~r/TCP port 4100 is still in use after waiting for release/, fn ->
      PortCleaner.kill_ports!([4100], cmd_fun)
    end

    assert_received :lsof
    assert_received :kill
  end

  test "kill_default_ports! and kill_ports!/1 use the system command runner" do
    tmp_dir =
      Path.join(
        System.tmp_dir!(),
        "autopublishai-port-cleaner-#{System.unique_integer([:positive])}"
      )

    File.rm_rf!(tmp_dir)
    File.mkdir_p!(tmp_dir)

    marker_4000 = Path.join(tmp_dir, "lsof-4000")
    marker_5173 = Path.join(tmp_dir, "lsof-5173")

    lsof_script = Path.join(tmp_dir, "lsof")

    File.write!(
      lsof_script,
      """
      #!/bin/sh
      case \"$1\" in
        -tiTCP:4000)
          if [ -f \"#{marker_4000}\" ]; then
            exit 1
          fi
          touch \"#{marker_4000}\"
          printf '123\\n456\\n'
          exit 0
          ;;
        -tiTCP:4100)
          exit 1
          ;;
        -tiTCP:5173)
          if [ -f \"#{marker_5173}\" ]; then
            exit 1
          fi
          touch \"#{marker_5173}\"
          printf '789\\n'
          exit 0
          ;;
        -tiTCP:5555)
          exit 1
          ;;
        *)
          exit 1
          ;;
      esac
      """
    )

    kill_script = Path.join(tmp_dir, "kill")

    File.write!(
      kill_script,
      """
      #!/bin/sh
      exit 0
      """
    )

    File.chmod!(lsof_script, 0o755)
    File.chmod!(kill_script, 0o755)

    original_path = System.get_env("PATH")
    System.put_env("PATH", "#{tmp_dir}:#{original_path}")

    on_exit(fn ->
      if is_nil(original_path) do
        System.delete_env("PATH")
      else
        System.put_env("PATH", original_path)
      end

      File.rm_rf!(tmp_dir)
    end)

    assert :ok = PortCleaner.kill_default_ports!()
    assert :ok = PortCleaner.kill_ports!([5555])
  end
end
