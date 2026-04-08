defmodule AutopublishAi.Api.YouTubeMetadata do
  @moduledoc false

  @callback fetch(String.t()) ::
              {:ok,
               %{
                 video_id: String.t(),
                 title: String.t(),
                 channel_name: String.t(),
                 canonical_url: String.t()
               }}
              | {:error, term()}

  @spec fetch(String.t()) :: {:ok, map()} | {:error, term()}
  def fetch(url) when is_binary(url) do
    provider().fetch(url)
  end

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :youtube_metadata_provider,
      AutopublishAi.Api.YouTubeMetadata.OEmbed
    )
  end
end

defmodule AutopublishAi.Api.YouTubeMetadata.OEmbed do
  @moduledoc false

  @behaviour AutopublishAi.Api.YouTubeMetadata

  @oembed_url "https://www.youtube.com/oembed"

  @spec fetch(String.t()) :: {:ok, map()} | {:error, term()}
  def fetch(url) when is_binary(url) do
    with {:ok, video_id} <- parse_video_id(url),
         canonical_url <- canonical_video_url(video_id),
         {:ok, response} <-
           Req.get(@oembed_url,
             params: [url: canonical_url, format: "json"],
             receive_timeout: 10_000
           ),
         true <- response.status in 200..299,
         {:ok, payload} <- parse_payload(response.body) do
      {:ok,
       %{
         video_id: video_id,
         title: payload.title,
         channel_name: payload.channel_name,
         canonical_url: canonical_url
       }}
    else
      false -> {:error, :youtube_metadata_request_failed}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec parse_payload(term()) ::
          {:ok, %{title: String.t(), channel_name: String.t()}} | {:error, term()}
  defp parse_payload(%{"title" => title, "author_name" => channel_name})
       when is_binary(title) and is_binary(channel_name) do
    trimmed_title = String.trim(title)
    trimmed_channel_name = String.trim(channel_name)

    if trimmed_title != "" and trimmed_channel_name != "" do
      {:ok, %{title: trimmed_title, channel_name: trimmed_channel_name}}
    else
      {:error, :youtube_metadata_incomplete}
    end
  end

  defp parse_payload(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, decoded} -> parse_payload(decoded)
      {:error, reason} -> {:error, reason}
    end
  end

  defp parse_payload(_body), do: {:error, :youtube_metadata_unexpected_response}

  @spec parse_video_id(String.t()) :: {:ok, String.t()} | {:error, term()}
  defp parse_video_id(url) do
    uri = URI.parse(String.trim(url))
    host = String.downcase(uri.host || "")

    cond do
      host == "youtu.be" ->
        first_path_segment(uri.path)

      String.ends_with?(host, "youtube.com") or String.ends_with?(host, "youtube-nocookie.com") ->
        parse_youtube_path(uri)

      true ->
        {:error, :invalid_youtube_url}
    end
  end

  @spec parse_youtube_path(URI.t()) :: {:ok, String.t()} | {:error, term()}
  defp parse_youtube_path(%URI{path: path, query: query}) do
    segments = path_segments(path)
    query_params = URI.decode_query(query || "")

    cond do
      is_binary(query_params["v"]) and query_params["v"] != "" ->
        {:ok, query_params["v"]}

      match?(["shorts", _video_id], segments) ->
        {:ok, Enum.at(segments, 1)}

      match?(["embed", _video_id], segments) ->
        {:ok, Enum.at(segments, 1)}

      match?(["live", _video_id], segments) ->
        {:ok, Enum.at(segments, 1)}

      true ->
        {:error, :invalid_youtube_url}
    end
  end

  @spec first_path_segment(String.t() | nil) :: {:ok, String.t()} | {:error, term()}
  defp first_path_segment(path) when is_binary(path) do
    case path_segments(path) do
      [video_id | _rest] when video_id != "" -> {:ok, video_id}
      _ -> {:error, :invalid_youtube_url}
    end
  end

  defp first_path_segment(_path), do: {:error, :invalid_youtube_url}

  @spec path_segments(String.t() | nil) :: [String.t()]
  defp path_segments(path) when is_binary(path) do
    path
    |> String.split("/", trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp path_segments(_path), do: []

  @spec canonical_video_url(String.t()) :: String.t()
  defp canonical_video_url(video_id) do
    "https://www.youtube.com/watch?v=#{video_id}"
  end
end
