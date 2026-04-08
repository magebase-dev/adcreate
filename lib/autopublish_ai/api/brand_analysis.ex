defmodule AutopublishAi.Api.BrandAnalysis do
  @moduledoc false

  import Ecto.Query

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  @callback analyze(Site.t(), SiteBrandDocument.t(), [map()], Workspace.t()) ::
              {:ok, map()} | {:error, term()}

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :brand_analysis_provider,
      AutopublishAi.Api.BrandAnalysis.OpenRouter
    )
  end

  @spec refresh_site!(String.t(), String.t()) :: map()
  def refresh_site!(workspace_id, site_id) do
    site = Repo.get_by!(Site, id: site_id, workspace_id: workspace_id)
    workspace = Repo.get_by!(Workspace, id: workspace_id)
    document = latest_site_brand_document!(site.id)
    articles = recent_articles(site)

    case provider().analyze(site, document, articles, workspace) do
      {:ok, analysis} -> persist_run!(site, articles, analysis)
      {:error, reason} -> raise "failed to refresh brand analysis: #{inspect(reason)}"
    end
  end

  @spec refresh_all_sites!() :: non_neg_integer()
  def refresh_all_sites! do
    Repo.all(
      from(site in Site,
        where: site.onboarding_status == "completed",
        order_by: [asc: site.workspace_id, asc: site.id]
      )
    )
    |> Enum.reduce(0, fn site, count ->
      refresh_site!(site.workspace_id, site.id)
      count + 1
    end)
  end

  @spec latest_site_brand_document!(Ecto.UUID.t()) :: SiteBrandDocument.t()
  defp latest_site_brand_document!(site_id) do
    case Repo.one(
           from(document in SiteBrandDocument,
             where: document.site_id == ^site_id,
             order_by: [desc: document.scraped_at],
             limit: 1
           )
         ) do
      nil -> raise "brand analysis requires a scraped site brand document"
      document -> document
    end
  end

  @spec recent_articles(Site.t()) :: [map()]
  defp recent_articles(%Site{} = site) do
    Repo.all(
      from(article in Article,
        where: article.site_id == ^site.id and article.tenant == ^site.tenant,
        order_by: [desc: article.inserted_at],
        limit: 5,
        select: %{title: article.title, keywords: article.keywords}
      )
    )
  end

  @spec persist_run!(Site.t(), [map()], map()) :: map()
  defp persist_run!(%Site{} = site, articles, analysis) do
    article_count = length(articles)
    recent_titles = Enum.map(articles, & &1.title)

    normalized_analysis =
      analysis
      |> Map.put_new("site_name", site.name)
      |> Map.put_new("primary_domain", site.primary_domain)
      |> Map.put("article_count", article_count)
      |> Map.put("recent_titles", recent_titles)

    now = DateTime.utc_now() |> DateTime.truncate(:microsecond)

    %GenerationJob{}
    |> GenerationJob.changeset(%{
      workspace_id: site.workspace_id,
      site_id: site.id,
      job_type: "brand_analysis",
      status: "completed",
      input_json: %{"site_id" => site.id},
      output_json: normalized_analysis,
      started_at: now,
      completed_at: now
    })
    |> Repo.insert!()

    normalized_analysis
  end
end

defmodule AutopublishAi.Api.BrandAnalysis.OpenRouter do
  @moduledoc false

  @behaviour AutopublishAi.Api.BrandAnalysis

  alias AutopublishAi.Api.ReqLlm

  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace

  @spec analyze(Site.t(), SiteBrandDocument.t(), [map()], Workspace.t()) ::
          {:ok, map()} | {:error, term()}
  def analyze(%Site{} = site, %SiteBrandDocument{} = document, articles, %Workspace{} = workspace) do
    prompt_context =
      ReqLLM.Context.new([
        ReqLLM.Context.system(system_prompt()),
        ReqLLM.Context.user(Jason.encode!(user_prompt(site, document, articles)))
      ])

    with {:ok, api_key} <- api_key(),
         {:ok, body} <-
           ReqLlm.generate_text(
             "openrouter:#{ArticleGeneration.resolve_model(workspace)}",
             prompt_context,
             api_key: api_key,
             temperature: 0.3,
             response_format: %{type: "json_object"},
             provider_options: [app_referer: "http://localhost", app_title: "AutoPublish AI"],
             receive_timeout: 120_000
           ),
         {:ok, result} <- handle_response(body) do
      {:ok, result}
    else
      {:error, {:http_error, status, body}} ->
        {:error, {:brand_analysis_http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @spec system_prompt() :: String.t()
  defp system_prompt do
    """
    You analyze a site and its published content for brand positioning.
    Return valid JSON only with keys summary, brand_voice, and top_keywords.
    - summary: 1-2 sentences describing the site's editorial direction
    - brand_voice: a short label for the brand voice
    - top_keywords: an array of keyword objects with keyword and count fields
    """
  end

  @spec user_prompt(Site.t(), SiteBrandDocument.t(), [map()]) :: map()
  defp user_prompt(site, document, articles) do
    %{
      site_name: site.name,
      site_domain: site.primary_domain,
      brand_voice_hint: site.brand_voice,
      brand_overview: site.brand_overview,
      key_features: site.key_features,
      source_url: document.source_url,
      page_title: document.page_title,
      landing_page_excerpt: String.slice(document.content_markdown || "", 0, 5_000),
      recent_articles:
        Enum.map(articles, fn article ->
          %{
            title: article.title,
            keywords: List.wrap(article.keywords || [])
          }
        end)
    }
  end

  @spec handle_response(map() | binary()) :: {:ok, map()} | {:error, term()}
  defp handle_response(body) do
    case parse_response(body) do
      {:ok, analysis} -> {:ok, analysis}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec parse_response(map() | binary()) :: {:ok, map()} | {:error, term()}
  defp parse_response(body) when is_binary(body) do
    case String.trim(body) do
      "" ->
        {:error, :unexpected_brand_analysis_response}

      trimmed ->
        case Jason.decode(trimmed) do
          {:ok, payload} -> parse_response(payload)
          {:error, reason} -> {:error, reason}
        end
    end
  end

  defp parse_response(
         %{"summary" => _summary, "brand_voice" => _brand_voice, "top_keywords" => _top_keywords} =
           payload
       ) do
    {:ok, normalize_payload(payload)}
  end

  defp parse_response(
         %{summary: _summary, brand_voice: _brand_voice, top_keywords: _top_keywords} = payload
       ) do
    {:ok, normalize_payload(payload)}
  end

  defp parse_response(%{"choices" => [%{"message" => %{"content" => content}} | _]}) do
    case Jason.decode(content) do
      {:ok, payload} -> {:ok, normalize_payload(payload)}
      {:error, reason} -> {:error, reason}
    end
  end

  defp parse_response(_body), do: {:error, :unexpected_brand_analysis_response}

  @spec normalize_payload(map()) :: map()
  defp normalize_payload(payload) do
    %{
      "summary" => Map.get(payload, "summary", "") |> normalize_text(),
      "brand_voice" => Map.get(payload, "brand_voice", ""),
      "top_keywords" => normalize_keywords(Map.get(payload, "top_keywords", []))
    }
  end

  @spec normalize_keywords(term()) :: [map()]
  defp normalize_keywords(values) when is_list(values) do
    values
    |> Enum.map(fn
      %{"keyword" => keyword, "count" => count} ->
        %{"keyword" => normalize_text(keyword), "count" => normalize_count(count)}

      %{keyword: keyword, count: count} ->
        %{"keyword" => normalize_text(keyword), "count" => normalize_count(count)}

      keyword when is_binary(keyword) ->
        %{"keyword" => String.trim(keyword), "count" => 1}

      _other ->
        nil
    end)
    |> Enum.reject(&is_nil/1)
    |> Enum.reject(fn %{"keyword" => keyword} -> keyword == "" end)
  end

  defp normalize_keywords(_values), do: []

  @spec normalize_text(term()) :: String.t()
  defp normalize_text(value) when is_binary(value), do: String.trim(value)
  defp normalize_text(value) when is_atom(value), do: Atom.to_string(value)
  defp normalize_text(value) when is_integer(value), do: Integer.to_string(value)
  defp normalize_text(value) when is_float(value), do: :erlang.float_to_binary(value)
  defp normalize_text(nil), do: ""
  defp normalize_text(value), do: to_string(value)

  @spec normalize_count(term()) :: non_neg_integer()
  defp normalize_count(value) when is_integer(value) and value >= 0, do: value

  defp normalize_count(value) when is_binary(value) do
    case Integer.parse(value) do
      {parsed, ""} when parsed >= 0 -> parsed
      _ -> 0
    end
  end

  defp normalize_count(_value), do: 0

  @spec api_key() :: {:ok, String.t()} | {:error, :missing_openrouter_api_key}
  defp api_key do
    case System.get_env("OPENROUTER_API_KEY") do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, :missing_openrouter_api_key}
    end
  end
end

defmodule AutopublishAi.Api.BrandAnalysis.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.BrandAnalysis

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace

  @spec analyze(Site.t(), SiteBrandDocument.t(), [map()], Workspace.t()) :: {:ok, map()}
  def analyze(%Site{} = site, _document, articles, _workspace) do
    keywords =
      articles
      |> Enum.flat_map(fn article -> List.wrap(article.keywords || []) end)
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.frequencies()
      |> Enum.sort_by(fn {keyword, count} -> {-count, keyword} end)
      |> Enum.map(fn {keyword, count} -> %{"keyword" => keyword, "count" => count} end)

    summary =
      case length(articles) do
        0 ->
          "No articles available yet for analysis."

        article_count ->
          "Analyzed #{article_count} article(s) for site voice and content direction."
      end

    {:ok,
     %{
       "summary" => summary,
       "brand_voice" => site.brand_voice || "Clear and helpful",
       "top_keywords" => keywords
     }}
  end
end
