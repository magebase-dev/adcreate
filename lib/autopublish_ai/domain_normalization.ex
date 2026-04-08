defmodule AutopublishAi.DomainNormalization do
  @moduledoc false

  @spec normalize(term()) :: String.t()
  def normalize(domain) when is_binary(domain) do
    domain
    |> String.trim()
    |> normalize_url_host()
    |> String.trim_trailing("/")
    |> String.downcase()
  end

  def normalize(_domain), do: ""

  defp normalize_url_host(domain) do
    case URI.parse(domain) do
      %URI{host: host} when is_binary(host) and host != "" -> host
      _ -> domain
    end
  end
end
