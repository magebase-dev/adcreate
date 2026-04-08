defmodule AutopublishAiWeb.FormValidators do
  @moduledoc false

  @hostname_regex ~r/^(?=.{1,253}$)(?!-)(?:[A-Za-z0-9-]{1,63}\.)+[A-Za-z0-9-]{2,63}$/
  @site_slug_regex ~r/^[a-z0-9]+(?:-[a-z0-9]+)*$/

  @spec http_url?(String.t() | nil) :: boolean()
  def http_url?(value) when is_binary(value) do
    case URI.parse(String.trim(value)) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
        true

      _ ->
        false
    end
  end

  def http_url?(_value), do: false

  @spec hostname?(String.t() | nil) :: boolean()
  def hostname?(value) when is_binary(value) do
    value
    |> String.trim()
    |> then(fn trimmed -> Regex.match?(@hostname_regex, trimmed) end)
  end

  def hostname?(_value), do: false

  @spec hostname_or_http_url?(String.t() | nil) :: boolean()
  def hostname_or_http_url?(value) when is_binary(value) do
    trimmed = String.trim(value)

    if String.contains?(trimmed, "://") do
      http_url?(trimmed)
    else
      hostname?(trimmed)
    end
  end

  def hostname_or_http_url?(_value), do: false

  @spec email?(String.t() | nil) :: boolean()
  def email?(value) when is_binary(value) do
    String.trim(value) =~ ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/
  end

  def email?(_value), do: false

  @spec site_slug?(String.t() | nil) :: boolean()
  def site_slug?(value) when is_binary(value) do
    trimmed = String.trim(value)

    byte_size(trimmed) in 3..63 and Regex.match?(@site_slug_regex, trimmed)
  end

  def site_slug?(_value), do: false

  @spec youtube_urls?(String.t() | nil) :: boolean()
  def youtube_urls?(value) when is_binary(value) do
    value
    |> String.split(~r/[\s,]+/, trim: true)
    |> Enum.all?(&youtube_url?/1)
  end

  def youtube_urls?(_value), do: false

  @spec youtube_url?(String.t() | nil) :: boolean()
  def youtube_url?(value) when is_binary(value) do
    case URI.parse(String.trim(value)) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
        youtube_host?(host)

      _ ->
        false
    end
  end

  def youtube_url?(_value), do: false

  @spec youtube_host?(String.t()) :: boolean()
  defp youtube_host?(host) do
    host == "youtu.be" or String.contains?(host, "youtube.com")
  end
end
