defmodule AutopublishAi.Config.EnvFile do
  @moduledoc false

  @env_line_regex ~r/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$/

  @spec load!(Path.t()) :: :ok
  def load!(path) do
    if File.exists?(path) do
      path
      |> File.read!()
      |> String.split(~r/\R/, trim: true)
      |> Enum.each(&load_line!(path, &1))

      :ok
    else
      raise "expected env file at #{path}"
    end
  end

  @spec load_line!(Path.t(), String.t()) :: :ok
  defp load_line!(_path, line) do
    trimmed = String.trim(line)

    cond do
      trimmed == "" ->
        :ok

      String.starts_with?(trimmed, "#") ->
        :ok

      true ->
        case Regex.run(@env_line_regex, line, capture: :all_but_first) do
          [key, raw_value] ->
            System.put_env(key, parse_value(raw_value))
            :ok

          nil ->
            raise "invalid env entry in #{line}"
        end
    end
  end

  @spec parse_value(String.t()) :: String.t()
  defp parse_value(raw_value) do
    raw_value
    |> String.trim()
    |> strip_inline_comment()
    |> strip_quotes()
  end

  @spec strip_inline_comment(String.t()) :: String.t()
  defp strip_inline_comment(value) do
    case Regex.run(~r/^(.*?)(?:\s+#.*)$/, value, capture: :all_but_first) do
      [clean_value] -> String.trim_trailing(clean_value)
      nil -> value
    end
  end

  @spec strip_quotes(String.t()) :: String.t()
  defp strip_quotes(<<34, rest::binary>>) do
    case String.ends_with?(rest, "\"") do
      true -> String.slice(rest, 0, byte_size(rest) - 1)
      false -> "\"" <> rest
    end
  end

  defp strip_quotes(<<39, rest::binary>>) do
    case String.ends_with?(rest, "'") do
      true -> String.slice(rest, 0, byte_size(rest) - 1)
      false -> "'" <> rest
    end
  end

  defp strip_quotes(value), do: value
end
