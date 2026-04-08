defmodule AutopublishAi.Notifications.ErrorEmail do
  @moduledoc false

  require Logger

  alias Swoosh.Email

  @type log_event :: %{
          required(:level) => Logger.level(),
          required(:msg) => term(),
          required(:meta) => map()
        }
  @type config :: keyword()

  @spec notify(log_event(), config()) :: :ok | {:error, term()}
  def notify(%{level: level} = event, opts) do
    if Logger.compare_levels(level, :error) in [:eq, :gt] do
      email = build_email(event, opts)

      case Keyword.fetch!(opts, :mailer).deliver(email) do
        {:ok, _delivery} ->
          :ok

        {:error, reason} ->
          Logger.warning("[ErrorEmail] delivery failed", reason: inspect(reason))
          {:error, reason}
      end
    else
      :ok
    end
  end

  @spec build_email(log_event(), config()) :: Email.t()
  defp build_email(%{level: level, msg: msg, meta: meta}, opts) do
    recipient = Keyword.fetch!(opts, :recipient)
    sender_email = Keyword.fetch!(opts, :sender_email)
    sender_name = Keyword.fetch!(opts, :sender_name)

    Email.new()
    |> Email.from({sender_name, sender_email})
    |> Email.to(recipient)
    |> Email.subject(subject(level))
    |> Email.text_body(render_body(level, msg, meta))
  end

  @spec subject(Logger.level()) :: String.t()
  defp subject(level) do
    "[#{String.upcase(Atom.to_string(level))}] #{AutopublishAi.app_name()} production error"
  end

  @spec render_body(Logger.level(), term(), map()) :: String.t()
  defp render_body(level, msg, meta) do
    {module_line, function_line} =
      case Map.get(meta, :mfa) do
        {module, function, arity} ->
          {"Module: #{inspect(module)}", "Function: #{function}/#{arity}"}

        _ ->
          {nil, nil}
      end

    file_line =
      case Map.get(meta, :file) do
        nil -> nil
        file -> "File: #{to_string(file)}"
      end

    line_line =
      case Map.get(meta, :line) do
        nil -> nil
        line -> "Line: #{line}"
      end

    request_id_line =
      case Map.get(meta, :request_id) do
        nil -> nil
        request_id -> "Request ID: #{request_id}"
      end

    crash_reason_line =
      case Map.get(meta, :crash_reason) do
        nil -> nil
        crash_reason -> "Crash reason: #{inspect(crash_reason, pretty: true, limit: :infinity)}"
      end

    summary_lines =
      [
        "Level: #{level}",
        "Message: #{render_message(msg)}",
        module_line,
        function_line,
        file_line,
        line_line,
        request_id_line,
        crash_reason_line
      ]
      |> Enum.reject(&is_nil/1)

    [Enum.join(summary_lines, "\n"), render_extra_metadata(meta)]
    |> Enum.reject(&(&1 == []))
    |> Enum.map_join("\n\n", fn
      section when is_binary(section) -> section
      section when is_list(section) -> Enum.join(section, "\n")
    end)
  end

  @spec render_message(term()) :: String.t()
  defp render_message({:string, message}), do: IO.iodata_to_binary(message)

  defp render_message({:report, report}) do
    report
    |> Logger.format_report()
    |> then(fn {format, args} -> :io_lib.format(format, args) end)
    |> IO.iodata_to_binary()
  end

  defp render_message({format, args}) do
    :io_lib.format(format, args) |> IO.iodata_to_binary()
  end

  @spec render_extra_metadata(map()) :: [String.t()]
  defp render_extra_metadata(meta) do
    meta
    |> Map.drop([:crash_reason, :file, :line, :mfa, :request_id])
    |> Enum.sort_by(fn {key, _value} -> Atom.to_string(key) end)
    |> Enum.map(fn {key, value} -> "#{key}: #{inspect(value, pretty: true, limit: :infinity)}" end)
    |> case do
      [] -> []
      lines -> ["Metadata:" | lines]
    end
  end
end
