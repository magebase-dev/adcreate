defmodule AutopublishAi.Api.SiteInspector do
  @moduledoc false

  @callback inspect_site(String.t(), keyword()) :: {:ok, map()} | {:error, term()}

  @spec inspect_site(String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def inspect_site(url, opts \\ []) when is_binary(url) and is_list(opts) do
    provider().inspect_site(url, opts)
  end

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :site_inspector_provider,
      AutopublishAi.Api.SiteInspector.HttpProvider
    )
  end
end

defmodule AutopublishAi.Api.SiteInspector.HttpProvider do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteInspector

  alias AutopublishAi.Integrations.HttpClient

  @user_agent "Mozilla/5.0 (compatible; AutoPublishAI-SiteInspector/1.0; +https://autopublishai.com)"
  @default_page_limit 5

  @spec inspect_site(String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def inspect_site(url, opts \\ []) when is_binary(url) and is_list(opts) do
    normalized_url = normalize_url(url)
    page_limit = Keyword.get(opts, :page_limit, @default_page_limit)

    with {:ok, root_page} <- fetch_root_page(normalized_url) do
      pages =
        normalized_url
        |> candidate_urls(root_page, page_limit)
        |> Enum.map(&fetch_page_record/1)

      {:ok, build_summary(normalized_url, pages)}
    end
  end

  @spec fetch_root_page(String.t()) :: {:ok, map()} | {:error, term()}
  defp fetch_root_page(url) do
    {duration_us, response} = :timer.tc(fn -> request_page(url) end)
    response_time_ms = System.convert_time_unit(duration_us, :microsecond, :millisecond)

    with {:ok, %Req.Response{status: status, body: body}} <- response,
         true <- status in 200..299,
         {:ok, document} <- Floki.parse_document(body) do
      {:ok, page_details(url, status, response_time_ms, body, document)}
    else
      false -> {:error, :site_inspector_root_request_failed}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec candidate_urls(String.t(), map(), pos_integer()) :: [String.t()]
  defp candidate_urls(root_url, root_page, page_limit) do
    discovered_urls =
      case sitemap_urls(root_url) do
        [] -> Map.get(root_page, "internal_links", [])
        urls -> urls
      end

    [root_url | discovered_urls]
    |> Enum.uniq()
    |> Enum.take(page_limit)
  end

  @spec sitemap_urls(String.t()) :: [String.t()]
  defp sitemap_urls(root_url) do
    sitemap_url =
      root_url
      |> URI.parse()
      |> Map.put(:path, "/sitemap.xml")
      |> Map.put(:query, nil)
      |> Map.put(:fragment, nil)
      |> URI.to_string()

    case request_page(sitemap_url) do
      {:ok, %Req.Response{status: status, body: body}}
      when status in 200..299 and is_binary(body) ->
        Regex.scan(~r/<loc>\s*([^<]+)\s*<\/loc>/i, body, capture: :all_but_first)
        |> List.flatten()
        |> Enum.map(&normalize_internal_link(&1, URI.parse(root_url)))
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  @spec fetch_page_record(String.t()) :: map()
  defp fetch_page_record(url) do
    {duration_us, response} = :timer.tc(fn -> request_page(url) end)
    response_time_ms = System.convert_time_unit(duration_us, :microsecond, :millisecond)

    case response do
      {:ok, %Req.Response{status: status, body: body}}
      when status in 200..299 and is_binary(body) ->
        case Floki.parse_document(body) do
          {:ok, document} ->
            page_details(url, status, response_time_ms, body, document)

          {:error, _reason} ->
            failed_page_details(url, status, response_time_ms, ["invalid_html"])
        end

      {:ok, %Req.Response{status: status}} ->
        failed_page_details(url, status, response_time_ms, ["request_failed"])

      {:error, reason} ->
        failed_page_details(url, 0, response_time_ms, ["transport_error", inspect(reason)])
    end
  end

  @spec request_page(String.t()) :: {:ok, Req.Response.t()} | {:error, Exception.t()}
  defp request_page(url) do
    HttpClient.request(:get, url,
      headers: [{"user-agent", @user_agent}],
      receive_timeout: 20_000
    )
  end

  @spec page_details(String.t(), integer(), non_neg_integer(), String.t(), tuple()) :: map()
  defp page_details(url, status, response_time_ms, body, document) do
    title = page_title(document)
    meta_description = meta_description(document)
    h1_count = document |> Floki.find("h1") |> length()
    internal_links = extract_internal_links(document, url)
    word_count = body |> page_text(document) |> count_words()

    issues =
      []
      |> maybe_add_issue(title in [nil, ""], "missing_title")
      |> maybe_add_issue(meta_description in [nil, ""], "missing_meta_description")
      |> maybe_add_issue(h1_count == 0, "missing_h1")
      |> maybe_add_issue(word_count < 250, "thin_content")
      |> maybe_add_issue(internal_links == [], "no_internal_links")

    %{
      "url" => url,
      "status" => status,
      "title" => title,
      "meta_description" => meta_description,
      "word_count" => word_count,
      "internal_link_count" => length(internal_links),
      "internal_links" => internal_links,
      "response_time_ms" => response_time_ms,
      "issues" => issues
    }
  end

  @spec failed_page_details(String.t(), integer(), non_neg_integer(), [String.t()]) :: map()
  defp failed_page_details(url, status, response_time_ms, issues) do
    %{
      "url" => url,
      "status" => status,
      "title" => nil,
      "meta_description" => nil,
      "word_count" => 0,
      "internal_link_count" => 0,
      "internal_links" => [],
      "response_time_ms" => response_time_ms,
      "issues" => issues
    }
  end

  @spec page_title(tuple()) :: String.t() | nil
  defp page_title(document) do
    case document |> Floki.find("title") |> Floki.text(sep: " ") |> normalize_text() do
      "" -> nil
      title -> title
    end
  end

  @spec meta_description(tuple()) :: String.t() | nil
  defp meta_description(document) do
    case document
         |> Floki.find("meta[name='description']")
         |> Floki.attribute("content")
         |> List.first()
         |> normalize_text() do
      "" -> nil
      description -> description
    end
  end

  @spec page_text(String.t(), tuple()) :: String.t()
  defp page_text(_body, document) do
    document
    |> Floki.text(sep: " ")
    |> normalize_text()
  end

  @spec count_words(String.t()) :: non_neg_integer()
  defp count_words(text) do
    text
    |> String.split(~r/\s+/, trim: true)
    |> length()
  end

  @spec extract_internal_links(tuple(), String.t()) :: [String.t()]
  defp extract_internal_links(document, url) do
    base_uri = URI.parse(url)

    document
    |> Floki.attribute("a[href]", "href")
    |> Enum.map(&normalize_internal_link(&1, base_uri))
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  @spec normalize_internal_link(String.t(), URI.t()) :: String.t() | nil
  defp normalize_internal_link(href, base_uri) do
    trimmed_href = String.trim(href)

    cond do
      trimmed_href == "" ->
        nil

      String.starts_with?(trimmed_href, ["#", "mailto:", "javascript:", "tel:"]) ->
        nil

      true ->
        trimmed_href
        |> URI.parse()
        |> maybe_merge_relative_uri(base_uri)
        |> same_host_url(base_uri)
    end
  end

  @spec maybe_merge_relative_uri(URI.t(), URI.t()) :: URI.t()
  defp maybe_merge_relative_uri(%URI{scheme: nil, host: nil} = uri, base_uri),
    do: URI.merge(base_uri, uri)

  defp maybe_merge_relative_uri(uri, _base_uri), do: uri

  @spec same_host_url(URI.t(), URI.t()) :: String.t() | nil
  defp same_host_url(%URI{scheme: scheme, host: host} = uri, %URI{host: base_host})
       when scheme in ["http", "https"] and host == base_host do
    uri
    |> Map.put(:query, nil)
    |> Map.put(:fragment, nil)
    |> Map.update!(:path, fn
      nil -> "/"
      "" -> "/"
      path -> path
    end)
    |> URI.to_string()
  end

  defp same_host_url(_uri, _base_uri), do: nil

  @spec build_summary(String.t(), [map()]) :: map()
  defp build_summary(root_url, pages) do
    successful_pages = Enum.filter(pages, &(&1["status"] in 200..299))
    metadata_issues = Enum.count(successful_pages, &metadata_issue_page?/1)
    internal_link_issues = Enum.count(successful_pages, &internal_link_issue_page?/1)
    broken_pages = Enum.count(pages, &(&1["status"] not in 200..299))

    avg_word_count =
      case successful_pages do
        [] ->
          0

        _ ->
          round(
            Enum.sum(Enum.map(successful_pages, & &1["word_count"])) / length(successful_pages)
          )
      end

    content_gaps =
      successful_pages
      |> Enum.filter(&content_gap_page?(&1["issues"]))
      |> Enum.map(fn page ->
        %{
          "url" => page["url"],
          "issues" => page["issues"],
          "word_count" => page["word_count"]
        }
      end)

    host = URI.parse(root_url).host || root_url

    %{
      "summary" => "Inspected #{length(successful_pages)} pages from #{host}",
      "pages_crawled" => length(successful_pages),
      "pages_requested" => length(pages),
      "metadata_issues" => metadata_issues,
      "internal_link_issues" => internal_link_issues,
      "broken_pages" => broken_pages,
      "avg_word_count" => avg_word_count,
      "content_gaps" => content_gaps,
      "pages" => pages
    }
  end

  @spec metadata_issue_page?(map()) :: boolean()
  defp metadata_issue_page?(page) do
    Enum.any?(
      page["issues"],
      &(&1 in ["missing_title", "missing_meta_description", "missing_h1"])
    )
  end

  @spec internal_link_issue_page?(map()) :: boolean()
  defp internal_link_issue_page?(page) do
    Enum.any?(page["issues"], &(&1 == "no_internal_links"))
  end

  @spec content_gap_page?([String.t()]) :: boolean()
  defp content_gap_page?(issues) do
    Enum.any?(
      issues,
      &(&1 in ["thin_content", "missing_title", "missing_meta_description", "missing_h1"])
    )
  end

  @spec maybe_add_issue([String.t()], boolean(), String.t()) :: [String.t()]
  defp maybe_add_issue(issues, true, issue), do: issues ++ [issue]
  defp maybe_add_issue(issues, false, _issue), do: issues

  @spec normalize_text(String.t() | nil) :: String.t()
  defp normalize_text(nil), do: ""

  defp normalize_text(text) do
    text
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  @spec normalize_url(String.t()) :: String.t()
  defp normalize_url(url) do
    case URI.parse(String.trim(url)) do
      %URI{scheme: nil} = uri ->
        uri
        |> Map.put(:scheme, "https")
        |> URI.to_string()

      %URI{} = uri ->
        uri
        |> Map.put(:query, nil)
        |> Map.put(:fragment, nil)
        |> URI.to_string()
    end
  end
end
