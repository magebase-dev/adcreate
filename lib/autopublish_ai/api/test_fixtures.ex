defmodule AutopublishAi.Api.BrandKeywordResearch.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.BrandKeywordResearch

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument

  @spec suggest(Site.t(), SiteBrandDocument.t(), pos_integer(), String.t(), [String.t()]) ::
          {:ok, %{seed_keywords: [String.t()], llm_keywords: [String.t()]}}
  def suggest(site, document, page_number, _locale, existing_keywords) do
    base = brand_keyword_base(site, document)

    page_keywords =
      case page_number do
        1 ->
          %{
            seed_keywords: [
              "#{base} workflow",
              "#{base} ideas",
              "#{base} opportunities"
            ],
            llm_keywords: [
              "#{base} keyword research",
              "#{base} search visibility",
              "#{base} landing page"
            ]
          }

        _ ->
          %{
            seed_keywords: [
              "#{base} topic clusters #{page_number}",
              "#{base} editorial planning #{page_number}",
              "#{base} search visibility #{page_number}"
            ],
            llm_keywords: [
              "#{base} search visibility #{page_number}",
              "#{base} long tail content #{page_number}",
              "#{base} comparison pages #{page_number}"
            ]
          }
      end

    {:ok,
     %{
       seed_keywords: Enum.reject(page_keywords.seed_keywords, &(&1 in existing_keywords)),
       llm_keywords: Enum.reject(page_keywords.llm_keywords, &(&1 in existing_keywords))
     }}
  end

  @spec brand_keyword_base(Site.t(), SiteBrandDocument.t()) :: String.t()
  defp brand_keyword_base(site, document) do
    site_label = site_label(site, document)

    [site_label, document_topic(document, site_label)]
    |> Enum.reject(&(&1 == ""))
    |> Enum.join(" ")
    |> normalize_keyword_phrase()
  end

  @spec site_label(Site.t(), SiteBrandDocument.t()) :: String.t()
  defp site_label(site, document) do
    site_name = normalize_keyword_phrase(Map.get(site, :name) || Map.get(site, "name"))

    cond do
      site_name == "" ->
        site_host_label(site, document)

      generic_site_name?(site_name) ->
        case site_host_label(site, document) do
          "" -> site_name
          host_label -> host_label
        end

      true ->
        site_name
    end
  end

  @spec site_host_label(Site.t(), SiteBrandDocument.t()) :: String.t()
  defp site_host_label(site, document) do
    [
      document_source_url(document),
      Map.get(site, :primary_domain) || Map.get(site, "primary_domain")
    ]
    |> Enum.reject(&(&1 == nil or &1 == ""))
    |> Enum.map(&host_label/1)
    |> Enum.reject(&(&1 == ""))
    |> List.first()
    |> case do
      nil -> ""
      value -> value
    end
  end

  @spec document_source_url(SiteBrandDocument.t()) :: String.t()
  defp document_source_url(document) do
    Map.get(document, :source_url) || Map.get(document, "source_url") || ""
  end

  @spec host_label(String.t()) :: String.t()
  defp host_label(url) when is_binary(url) do
    normalized_url =
      url
      |> String.trim()
      |> case do
        "" -> ""
        value -> if String.contains?(value, "://"), do: value, else: "https://" <> value
      end

    case URI.parse(normalized_url) do
      %URI{host: host} when is_binary(host) and host != "" ->
        host
        |> String.replace_prefix("www.", "")
        |> String.split(".")
        |> List.first()
        |> normalize_keyword_phrase()

      _ ->
        ""
    end
  end

  defp host_label(_url), do: ""

  @spec document_topic(SiteBrandDocument.t(), String.t()) :: String.t()
  defp document_topic(document, site_label) do
    normalized_site_label = normalize_keyword_phrase(site_label)

    document
    |> document_feature_phrases()
    |> Enum.reject(&generic_topic?/1)
    |> Enum.reject(&(&1 == normalized_site_label))
    |> List.first()
    |> case do
      nil -> ""
      topic -> topic
    end
  end

  @spec document_feature_phrases(SiteBrandDocument.t()) :: [String.t()]
  defp document_feature_phrases(document) do
    document_text =
      Map.get(document, :content_markdown) ||
        Map.get(document, "content_markdown") ||
        Map.get(document, :content_text) ||
        Map.get(document, "content_text") ||
        ""

    document_text
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.flat_map(&feature_line/1)
    |> Enum.map(&normalize_keyword_phrase/1)
    |> Enum.reject(&(&1 == ""))
  end

  @spec feature_line(String.t()) :: [String.t()]
  defp feature_line(""), do: []

  defp feature_line(line) do
    cond do
      String.starts_with?(line, ["- ", "* "]) ->
        [line |> String.trim_leading("- ") |> String.trim_leading("* ")]

      Regex.match?(~r/^[#]{1,3}\s+/, line) ->
        [String.replace(line, ~r/^[#]{1,3}\s+/, "")]

      true ->
        []
    end
  end

  @spec generic_site_name?(String.t()) :: boolean()
  defp generic_site_name?(value) do
    value in ["site", "test landing page"]
  end

  @spec generic_topic?(String.t()) :: boolean()
  defp generic_topic?(value) do
    value in ["core workflow", "workflow", "overview", "features", "test landing page"]
  end

  @spec normalize_keyword_phrase(term()) :: String.t()
  defp normalize_keyword_phrase(value) when is_binary(value) do
    value
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/u, " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  defp normalize_keyword_phrase(value), do: value |> to_string() |> normalize_keyword_phrase()
end

defmodule AutopublishAi.Api.KeywordResearchSuggestions.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.KeywordResearchSuggestions

  @spec fetch(String.t(), String.t(), String.t()) :: {:ok, [String.t()]}
  def fetch(seed_keyword, _platform, _locale) do
    root = keyword_root(seed_keyword)

    suggestions =
      case root do
        "" ->
          []

        value ->
          [
            "#{value} pricing",
            "#{value} examples",
            "#{value} alternatives"
          ]
      end

    {:ok, suggestions}
  end

  @spec keyword_root(String.t()) :: String.t()
  defp keyword_root(seed_keyword) do
    seed_keyword
    |> normalize_keyword_phrase()
    |> String.replace(
      ~r/\s+(workflow|ideas?|opportunities|keyword research|search visibility(?:\s+\d+)?|landing page|topic clusters(?:\s+\d+)?|editorial planning(?:\s+\d+)?|related keywords(?:\s+\d+)?|long tail content(?:\s+\d+)?|comparison pages(?:\s+\d+)?)$/i,
      ""
    )
    |> String.trim()
  end

  @spec normalize_keyword_phrase(term()) :: String.t()
  defp normalize_keyword_phrase(value) when is_binary(value) do
    value
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/u, " ")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  defp normalize_keyword_phrase(value), do: value |> to_string() |> normalize_keyword_phrase()
end

defmodule AutopublishAi.Api.ArticleGeneration.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.ArticleGeneration

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  import Ecto.Query

  @spec generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          {:ok, map()}
  def generate(_workspace, site, article, job_type, params, model) do
    related_keywords =
      case Map.get(params, "keywords") || article.keywords do
        values when is_list(values) and values != [] ->
          values

        value when is_binary(value) and value != "" ->
          value
          |> String.split(",", trim: true)
          |> Enum.map(&String.trim/1)

        _ ->
          from(row in KeywordResearchRow,
            where: row.site_id == ^site.id,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 3,
            select: row.keyword
          )
          |> Repo.all()
      end

    related_snippet = related_keywords |> Enum.take(3) |> Enum.join(", ")

    if Map.get(params, "simulate_primary_failure", false) or
         String.contains?(article.title, "Fallback") do
      {:error,
       {:openrouter_http_error, 402,
        %{
          "error" => %{
            "code" => 402,
            "message" => "Primary provider intentionally failed in test fixture"
          }
        }}}
    else
      output =
        case job_type do
          "generate_outline" ->
            %{"outline" => ["Introduction", "What #{article.title} means", "Next steps"]}

          "generate_draft" ->
            keyword = Map.get(params, "primary_keyword") || article.title

            %{
              "draft_markdown" =>
                "# #{article.title}\n\nGenerated with #{model} for #{keyword}.\n\n## Introduction\n\nStubbed content. Related keywords: #{related_snippet}.\n",
              "meta_title" => article.title,
              "meta_description" => "Stubbed description for #{article.title}",
              "seo_score" => 91,
              "faq_schema_json" => %{"items" => []},
              "article_schema_json" => %{"headline" => article.title}
            }

          "rewrite_article" ->
            %{
              "draft_markdown" =>
                "# #{article.title}\n\nRewritten with #{model}.\n\n## Introduction\n\nStubbed rewrite content. Related keywords: #{related_snippet}.\n",
              "meta_title" => article.title,
              "meta_description" => "Stubbed rewrite description for #{article.title}",
              "seo_score" => 92,
              "faq_schema_json" => %{"items" => []},
              "article_schema_json" => %{"headline" => article.title}
            }

          "regenerate_section" ->
            %{
              "section" => Map.get(params, "section", "Introduction"),
              "content" => "Regenerated section with #{model}"
            }

          "seo_pass" ->
            %{
              "seo_score" => 94,
              "meta_title" => article.title,
              "meta_description" => "SEO pass for #{article.title}",
              "faq_schema_json" => %{"items" => []},
              "article_schema_json" => %{"headline" => article.title}
            }

          _ ->
            %{"status" => "completed"}
        end

      {:ok,
       %{
         provider: "openrouter",
         provider_model: model,
         prompt_snapshot: %{
           "job_type" => job_type,
           "model" => model,
           "article_id" => article.id,
           "article_title" => article.title,
           "primary_keyword" => Map.get(params, "primary_keyword") || article.title,
           "related_keywords" => related_keywords,
           "target_word_count" =>
             Map.get(params, "target_word_count") || article.target_word_count || 2000
         },
         output: output
       }}
    end
  end
end

defmodule AutopublishAi.Api.ArticleGeneration.GeminiTestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.ArticleGeneration

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  import Ecto.Query

  @spec generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          {:ok, map()}
  def generate(_workspace, site, article, job_type, params, _model) do
    related_keywords =
      case Map.get(params, "keywords") || article.keywords do
        values when is_list(values) and values != [] ->
          values

        value when is_binary(value) and value != "" ->
          value
          |> String.split(",", trim: true)
          |> Enum.map(&String.trim/1)

        _ ->
          from(row in KeywordResearchRow,
            where: row.site_id == ^site.id,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 3,
            select: row.keyword
          )
          |> Repo.all()
      end

    related_snippet = related_keywords |> Enum.take(3) |> Enum.join(", ")

    output =
      case job_type do
        "generate_outline" ->
          %{"outline" => ["Overview", "How it works", "Next steps"]}

        "generate_draft" ->
          keyword = Map.get(params, "primary_keyword") || article.title

          %{
            "draft_markdown" =>
              "# #{article.title}\n\nGenerated with gemini-3-flash-preview for #{keyword}.\n\n## Introduction\n\nGemini backup content. Related keywords: #{related_snippet}.\n",
            "meta_title" => article.title,
            "meta_description" => "Gemini backup description for #{article.title}",
            "seo_score" => 92,
            "faq_schema_json" => %{"items" => []},
            "article_schema_json" => %{"headline" => article.title}
          }

        "rewrite_article" ->
          %{
            "draft_markdown" =>
              "# #{article.title}\n\nRewritten with gemini-3-flash-preview.\n\n## Introduction\n\nGemini backup rewrite content. Related keywords: #{related_snippet}.\n",
            "meta_title" => article.title,
            "meta_description" => "Gemini backup rewrite description for #{article.title}",
            "seo_score" => 93,
            "faq_schema_json" => %{"items" => []},
            "article_schema_json" => %{"headline" => article.title}
          }

        "regenerate_section" ->
          %{
            "section" => Map.get(params, "section", "Introduction"),
            "content" => "Regenerated Gemini section"
          }

        "seo_pass" ->
          %{
            "seo_score" => 95,
            "meta_title" => article.title,
            "meta_description" => "Gemini SEO pass for #{article.title}",
            "faq_schema_json" => %{"items" => []},
            "article_schema_json" => %{"headline" => article.title}
          }

        _ ->
          %{"status" => "completed"}
      end

    {:ok,
     %{
       provider: "gemini",
       provider_model: "gemini-3-flash-preview",
       prompt_snapshot: %{
         "job_type" => job_type,
         "model" => "gemini-3-flash-preview",
         "article_id" => article.id,
         "article_title" => article.title,
         "primary_keyword" => Map.get(params, "primary_keyword") || article.title,
         "related_keywords" => related_keywords,
         "target_word_count" =>
           Map.get(params, "target_word_count") || article.target_word_count || 2000
       },
       output: output
     }}
  end
end

defmodule AutopublishAi.Api.GoogleSearchConsole.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.GoogleSearchConsole

  @spec fetch_performance(String.t(), Date.t(), Date.t()) :: {:ok, map()}
  def fetch_performance(property_id, start_date, end_date) do
    domain = String.replace_prefix(property_id, "sc-domain:", "")

    dates =
      [Date.add(end_date, -2), Date.add(end_date, -1), end_date]
      |> Enum.filter(&(Date.compare(&1, start_date) != :lt))

    {base_clicks, base_impressions} =
      if String.contains?(domain, "autopublishai.com") do
        {14, 180}
      else
        {48, 620}
      end

    daily_rows =
      dates
      |> Enum.with_index()
      |> Enum.map(fn {date, index} ->
        clicks = base_clicks + index * 3
        impressions = base_impressions + index * 25

        %{
          "date" => date,
          "clicks" => clicks,
          "impressions" => impressions,
          "ctr" => clicks / impressions,
          "average_position" => 8.5 - index * 0.4
        }
      end)

    {:ok,
     %{
       "daily_rows" => daily_rows,
       "top_pages" => [
         %{
           "url" => "https://#{domain}/pricing",
           "clicks" => base_clicks + 10,
           "impressions" => base_impressions + 150
         },
         %{
           "url" => "https://#{domain}/blog/content-ops",
           "clicks" => base_clicks + 6,
           "impressions" => base_impressions + 90
         }
       ],
       "top_queries" => [
         %{
           "query" => "#{domain} content automation",
           "clicks" => base_clicks + 8,
           "impressions" => base_impressions + 120
         },
         %{
           "query" => "#{domain} managed blog",
           "clicks" => base_clicks + 4,
           "impressions" => base_impressions + 70
         }
       ]
     }}
  end
end

defmodule AutopublishAi.Api.SiteInspector.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteInspector

  @spec inspect_site(String.t(), keyword()) :: {:ok, map()}
  def inspect_site(url, _opts \\ []) do
    host = URI.parse(url).host || "example.com"

    {:ok,
     %{
       "summary" => "Inspected 3 pages from #{host}",
       "pages_crawled" => 3,
       "pages_requested" => 3,
       "metadata_issues" => 2,
       "internal_link_issues" => 1,
       "broken_pages" => 0,
       "avg_word_count" => 428,
       "content_gaps" => [
         %{
           "url" => "https://#{host}/pricing",
           "issues" => ["thin_content", "missing_meta_description"],
           "word_count" => 132
         },
         %{
           "url" => "https://#{host}/about",
           "issues" => ["missing_h1"],
           "word_count" => 214
         }
       ],
       "pages" => [
         %{
           "url" => "https://#{host}",
           "status" => 200,
           "title" => "Home",
           "word_count" => 640,
           "internal_link_count" => 8,
           "response_time_ms" => 164,
           "issues" => []
         },
         %{
           "url" => "https://#{host}/pricing",
           "status" => 200,
           "title" => "Pricing",
           "word_count" => 132,
           "internal_link_count" => 1,
           "response_time_ms" => 188,
           "issues" => ["thin_content", "missing_meta_description"]
         },
         %{
           "url" => "https://#{host}/about",
           "status" => 200,
           "title" => "About",
           "word_count" => 214,
           "internal_link_count" => 0,
           "response_time_ms" => 173,
           "issues" => ["missing_h1", "no_internal_links"]
         }
       ]
     }}
  end
end

defmodule AutopublishAi.Api.YouTubeMetadata.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.YouTubeMetadata

  @spec fetch(String.t()) :: {:ok, map()} | {:error, term()}
  def fetch("https://www.youtube.com/watch?v=XzB6o4xxLQ4") do
    {:ok,
     %{
       video_id: "XzB6o4xxLQ4",
       title: "How to Build an AI Content Engine",
       channel_name: "AutoPublish AI",
       canonical_url: "https://www.youtube.com/watch?v=XzB6o4xxLQ4"
     }}
  end

  def fetch(url) when is_binary(url) do
    {:error, {:unexpected_fixture_url, url}}
  end
end

defmodule AutopublishAi.Api.SiteBrandIngestion.ScraperTestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteBrandIngestion.Scraper

  @spec scrape(String.t()) :: {:ok, map()}
  def scrape(url) do
    markdown = """
    # Test Landing Page

    AutoPublish AI helps agencies run managed blogs, keyword research, and auto-blogging.

    ## Core workflow

    - Research keywords
    - Generate articles
    - Publish automatically
    """

    {:ok,
     %{
       url: url,
       title: "Test Landing Page",
       html: "<html><body><h1>Test Landing Page</h1></body></html>",
       markdown: markdown,
       text:
         "AutoPublish AI helps agencies run managed blogs keyword research and auto-blogging. Research keywords. Generate articles. Publish automatically.",
       chunks: [
         "AutoPublish AI helps agencies run managed blogs keyword research and auto-blogging.",
         "Research keywords. Generate articles. Publish automatically."
       ]
     }}
  end
end

defmodule AutopublishAi.Api.SiteBrandIngestion.EmbeddingTestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.SiteBrandIngestion.EmbeddingProvider

  @dimensions 3072

  @spec embed_chunks([String.t()]) :: {:ok, [[float()]]}
  def embed_chunks(chunks) do
    {:ok,
     Enum.with_index(chunks, 1)
     |> Enum.map(fn {_chunk, chunk_index} ->
       Enum.map(1..@dimensions, fn dimension -> chunk_index + dimension / @dimensions end)
     end)}
  end
end
