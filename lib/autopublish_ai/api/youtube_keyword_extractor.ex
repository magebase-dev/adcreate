defmodule AutopublishAi.Api.YouTubeKeywordExtractor do
  @moduledoc false

  alias AutopublishAi.Api.YouTubeMetadata

  @user_agent "Mozilla/5.0 (compatible; AutoPublishAI/1.0)"
  @max_keywords 8
  @stop_words MapSet.new([
                "a",
                "an",
                "and",
                "are",
                "as",
                "at",
                "by",
                "for",
                "from",
                "how",
                "in",
                "into",
                "is",
                "it",
                "of",
                "on",
                "or",
                "our",
                "the",
                "this",
                "to",
                "video",
                "videos",
                "watch",
                "with",
                "youtube",
                "playlist",
                "channel",
                "official",
                "your"
              ])

  @spec extract(String.t() | [String.t()]) :: {:ok, [String.t()]} | {:error, term()}
  def extract(urls) when is_binary(urls) or is_list(urls) do
    with normalized_urls when normalized_urls != [] <- normalize_urls(urls),
         {:ok, keywords} <- extract_keywords(normalized_urls),
         true <- keywords != [] do
      {:ok, Enum.take(Enum.uniq(keywords), @max_keywords)}
    else
      [] -> {:error, :no_keywords_extracted}
      false -> {:error, :no_keywords_extracted}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec extract_keywords([String.t()]) :: {:ok, [String.t()]} | {:error, term()}
  defp extract_keywords(urls) do
    Enum.reduce_while(urls, {:ok, []}, fn url, {:ok, acc} ->
      case extract_keywords_from_url(url) do
        {:ok, keywords} -> {:cont, {:ok, acc ++ keywords}}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  @spec extract_keywords_from_url(String.t()) :: {:ok, [String.t()]} | {:error, term()}
  defp extract_keywords_from_url(url) do
    if playlist_url?(url) do
      fetch_playlist_keywords(url)
    else
      case YouTubeMetadata.fetch(url) do
        {:ok, metadata} ->
          {:ok, keywords_from_texts([metadata.title, metadata.channel_name])}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @spec fetch_playlist_keywords(String.t()) :: {:ok, [String.t()]} | {:error, term()}
  defp fetch_playlist_keywords(url) do
    with {:ok, response} <-
           Req.get(url,
             headers: [{"user-agent", @user_agent}],
             receive_timeout: 10_000
           ),
         true <- response.status in 200..299,
         {:ok, document} <- Floki.parse_document(response.body),
         keywords when keywords != [] <- keywords_from_html(document) do
      {:ok, keywords}
    else
      false -> {:error, :youtube_playlist_request_failed}
      [] -> {:error, :no_keywords_extracted}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec keywords_from_html(tuple()) :: [String.t()]
  def keywords_from_html(document) do
    [
      meta_content(document, "meta[property='og:title']"),
      meta_content(document, "meta[property='og:description']"),
      meta_content(document, "meta[name='description']"),
      title_content(document)
    ]
    |> keywords_from_texts()
  end

  @spec keywords_from_texts([String.t() | nil]) :: [String.t()]
  def keywords_from_texts(texts) when is_list(texts) do
    texts
    |> Enum.flat_map(&keywords_from_text/1)
    |> Enum.reduce([], fn keyword, acc ->
      if keyword in acc do
        acc
      else
        acc ++ [keyword]
      end
    end)
  end

  @spec keywords_from_text(String.t() | nil) :: [String.t()]
  def keywords_from_text(text) when is_binary(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[^[:alnum:]\s]+/u, " ")
    |> String.split(~r/\s+/, trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == "" or MapSet.member?(@stop_words, &1) or String.length(&1) < 2))
  end

  def keywords_from_text(_text), do: []

  @spec playlist_url?(String.t()) :: boolean()
  def playlist_url?(url) when is_binary(url) do
    uri = URI.parse(String.trim(url))
    path = uri.path || ""
    query = URI.decode_query(uri.query || "")

    String.contains?(path, "/playlist") or
      (is_binary(query["list"]) and query["list"] != "")
  end

  def playlist_url?(_url), do: false

  @spec normalize_urls(String.t() | [String.t()]) :: [String.t()]
  defp normalize_urls(urls) when is_binary(urls) do
    urls
    |> String.split(~r/[\s,]+/, trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_urls(urls) when is_list(urls) do
    urls
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_urls(_urls), do: []

  @spec meta_content(tuple(), String.t()) :: String.t() | nil
  defp meta_content(document, selector) do
    document
    |> Floki.find(selector)
    |> Floki.attribute("content")
    |> List.first()
    |> normalize_text()
  end

  @spec title_content(tuple()) :: String.t() | nil
  defp title_content(document) do
    document
    |> Floki.find("title")
    |> Floki.text(sep: " ")
    |> normalize_text()
  end

  @spec normalize_text(String.t() | nil) :: String.t() | nil
  defp normalize_text(value) when is_binary(value) do
    trimmed = String.trim(value)

    if trimmed == "", do: nil, else: trimmed
  end

  defp normalize_text(_value), do: nil
end
