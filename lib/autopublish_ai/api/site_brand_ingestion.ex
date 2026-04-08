defmodule AutopublishAi.Api.SiteBrandIngestion do
  @moduledoc false

  alias AutopublishAi.Api.Models.Site

  @typedoc false
  @type scrape_result :: %{
          url: String.t(),
          title: String.t() | nil,
          html: String.t(),
          markdown: String.t(),
          text: String.t(),
          chunks: [String.t()]
        }

  defmodule Scraper do
    @moduledoc false

    @callback scrape(String.t()) ::
                {:ok, AutopublishAi.Api.SiteBrandIngestion.scrape_result()} | {:error, term()}
  end

  defmodule EmbeddingProvider do
    @moduledoc false

    @callback embed_chunks([String.t()]) :: {:ok, [[float()]]} | {:error, term()}
  end

  @spec scraper() :: module()
  def scraper do
    Application.get_env(
      :autopublish_ai,
      :site_landing_page_scraper_provider,
      AutopublishAi.Api.SiteBrandIngestion.HttpScraper
    )
  end

  @spec embedding_provider() :: module()
  def embedding_provider do
    Application.get_env(
      :autopublish_ai,
      :site_landing_page_embedding_provider,
      AutopublishAi.Api.SiteBrandIngestion.GeminiEmbedding
    )
  end

  @spec ingest(Site.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def ingest(%Site{} = _site, landing_page_url) do
    with {:ok, scrape} <- scraper().scrape(landing_page_url),
         {:ok, embeddings} <- embedding_provider().embed_chunks(scrape.chunks),
         true <- length(scrape.chunks) == length(embeddings) do
      {:ok,
       %{
         scrape: scrape,
         embeddings:
           Enum.zip(scrape.chunks, embeddings)
           |> Enum.with_index()
           |> Enum.map(fn {{chunk, embedding}, index} ->
             %{
               chunk_index: index,
               content_text: chunk,
               token_count: estimate_token_count(chunk),
               embedding: embedding
             }
           end)
       }}
    else
      false -> {:error, :embedding_count_mismatch}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec estimate_token_count(String.t()) :: non_neg_integer()
  defp estimate_token_count(text) do
    text
    |> String.split(~r/\s+/, trim: true)
    |> length()
  end
end

defmodule AutopublishAi.Api.SiteBrandIngestion.HttpScraper do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteBrandIngestion.Scraper

  @user_agent "Mozilla/5.0 (compatible; AutoPublishAI/1.0; +https://autopublishai.com)"
  @max_chunk_length 1800
  @nextjs_payload_noise ~r/^\$[A-Za-z0-9@]+$/

  @spec scrape(String.t()) :: {:ok, map()} | {:error, term()}
  def scrape(url) when is_binary(url) do
    normalized_url = normalize_url(url)

    with {:ok, response} <-
           Req.get(normalized_url,
             headers: [{"user-agent", @user_agent}],
             receive_timeout: 20_000
           ),
         true <- response.status in 200..299,
         {:ok, document} <- Floki.parse_document(response.body),
         markdown when markdown != "" <- markdown_from_document(document, response.body),
         text when text != "" <- plain_text_from_markdown(markdown),
         chunks when chunks != [] <- chunk_text(text) do
      {:ok,
       %{
         url: normalized_url,
         title: page_title(document),
         html: response.body,
         markdown: markdown,
         text: text,
         chunks: chunks
       }}
    else
      false -> {:error, :landing_page_request_failed}
      [] -> {:error, :landing_page_empty}
      "" -> {:error, :landing_page_empty}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec markdown_from_html(String.t()) :: String.t()
  def markdown_from_html(html) when is_binary(html) do
    case Floki.parse_document(html) do
      {:ok, document} -> markdown_from_document(document, html)
      {:error, _reason} -> markdown_from_nextjs_payload(html)
    end
  end

  @spec normalize_url(String.t()) :: String.t()
  defp normalize_url(url) do
    case URI.parse(String.trim(url)) do
      %URI{scheme: nil} -> "https://" <> String.trim(url)
      %URI{} -> String.trim(url)
    end
  end

  @spec page_title(tuple()) :: String.t() | nil
  defp page_title(document) do
    document
    |> Floki.find("title")
    |> Floki.text(sep: " ")
    |> normalize_text()
    |> case do
      "" -> nil
      value -> value
    end
  end

  @spec markdown_from_document(tuple(), String.t()) :: String.t()
  defp markdown_from_document(document, html) do
    markdown_from_dom(document)
    |> case do
      "" -> markdown_from_nextjs_payload(html)
      markdown -> markdown
    end
  end

  @spec markdown_from_dom(tuple()) :: String.t()
  defp markdown_from_dom(document) do
    document
    |> Floki.find("main, article, body")
    |> case do
      [] -> [document]
      roots -> roots
    end
    |> Enum.flat_map(&extract_blocks/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n\n")
    |> String.trim()
  end

  @spec markdown_from_nextjs_payload(String.t()) :: String.t()
  defp markdown_from_nextjs_payload(html) do
    Regex.scan(~r/\\\"children\\\":\\\"((?:\\\\\\.|[^"\\\\])*)\\\"/, html,
      capture: :all_but_first
    )
    |> List.flatten()
    |> Enum.map(&decode_nextjs_string/1)
    |> Enum.map(&normalize_text/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.reject(&Regex.match?(@nextjs_payload_noise, &1))
    |> Enum.reject(
      &(&1 in ["404: This page could not be found.", "This page could not be found."])
    )
    |> Enum.uniq()
    |> Enum.join("\n\n")
    |> String.trim()
  end

  @spec decode_nextjs_string(String.t()) :: String.t()
  defp decode_nextjs_string(encoded) do
    case Jason.decode("\"" <> encoded <> "\"") do
      {:ok, value} -> value
      {:error, _reason} -> encoded
    end
  end

  @spec extract_blocks(tuple()) :: [String.t()]
  defp extract_blocks(node) do
    selector = "h1, h2, h3, h4, p, li"

    node
    |> Floki.find(selector)
    |> Enum.map(&block_to_markdown/1)
  end

  @spec block_to_markdown(tuple()) :: String.t()
  defp block_to_markdown({tag, _attrs, _children} = node) when tag in ["h1", "h2", "h3", "h4"] do
    level =
      tag
      |> String.trim_leading("h")
      |> String.to_integer()

    prefix = String.duplicate("#", level)

    case node_text(node) do
      "" -> ""
      text -> prefix <> " " <> text
    end
  end

  defp block_to_markdown({"li", _attrs, _children} = node) do
    case node_text(node) do
      "" -> ""
      text -> "- " <> text
    end
  end

  defp block_to_markdown(node) do
    node_text(node)
  end

  @spec node_text(tuple()) :: String.t()
  defp node_text(node) do
    node
    |> Floki.text(sep: " ")
    |> normalize_text()
  end

  @spec normalize_text(String.t()) :: String.t()
  defp normalize_text(text) do
    text
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  @spec plain_text_from_markdown(String.t()) :: String.t()
  defp plain_text_from_markdown(markdown) do
    markdown
    |> String.replace(~r/^#+\s?/m, "")
    |> String.replace(~r/^-\s?/m, "")
    |> normalize_text()
  end

  @spec chunk_text(String.t()) :: [String.t()]
  defp chunk_text(text) do
    text
    |> String.split(~r/(?<=[.!?])\s+/, trim: true)
    |> Enum.reduce({[], ""}, fn sentence, {chunks, current} ->
      candidate = [current, sentence] |> Enum.reject(&(&1 == "")) |> Enum.join(" ")

      if String.length(candidate) > @max_chunk_length and current != "" do
        {chunks ++ [current], sentence}
      else
        {chunks, candidate}
      end
    end)
    |> then(fn {chunks, current} -> chunks ++ Enum.reject([current], &(&1 == "")) end)
  end
end

defmodule AutopublishAi.Api.SiteBrandIngestion.GeminiEmbedding do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteBrandIngestion.EmbeddingProvider

  alias AutopublishAi.Api.ReqLlm

  @model "google:gemini-embedding-001"

  @spec embed_chunks([String.t()]) :: {:ok, [[float()]]} | {:error, term()}
  def embed_chunks(chunks) when is_list(chunks) and chunks != [] do
    with {:ok, api_key} <- api_key(),
         {:ok, embeddings} <-
           ReqLlm.embed(@model, chunks,
             api_key: api_key,
             dimensions: 3072,
             provider_options: [task_type: "RETRIEVAL_DOCUMENT"],
             receive_timeout: 60_000
           ),
         true <- length(chunks) == length(embeddings) do
      {:ok, embeddings}
    else
      false -> {:error, :embedding_count_mismatch}
      {:error, {:http_error, status, body}} -> {:error, {:gemini_http_error, status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  def embed_chunks([]), do: {:error, :embedding_chunks_required}

  @spec api_key() :: {:ok, String.t()} | {:error, :missing_gemini_api_key}
  defp api_key do
    case System.get_env("GEMINI_API_KEY") do
      value when is_binary(value) and value != "" ->
        {:ok, value}

      _ ->
        case System.get_env("GOOGLE_API_KEY") do
          value when is_binary(value) and value != "" -> {:ok, value}
          _ -> {:error, :missing_gemini_api_key}
        end
    end
  end
end
