defmodule AutopublishAi.Api.VisibilityScan do
  @moduledoc false

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.VisibilityProject

  @type source_kind :: :verified | :synthetic | :fixture

  @callback analyze(
              Site.t(),
              SiteBrandDocument.t(),
              [map()],
              VisibilityProject.t(),
              map(),
              Workspace.t()
            ) ::
              {:ok, map()} | {:error, term()}
  @callback source_kind() :: source_kind()

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :visibility_scan_provider,
      AutopublishAi.Api.VisibilityScan.OpenRouter
    )
  end
end

defmodule AutopublishAi.Api.VisibilityScan.OpenRouter do
  @moduledoc false

  @behaviour AutopublishAi.Api.VisibilityScan

  alias AutopublishAi.Api.ReqLlm

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.Workspace

  @scan_models [
    %{
      label: "ChatGPT 5.4 mini",
      model: "openai/gpt-5.4-mini",
      platform: "chatgpt",
      search_mode: :tools
    },
    %{
      label: "Perplexity Sonar Pro Search",
      model: "perplexity/sonar-pro-search",
      platform: "perplexity",
      search_mode: :web_search_options
    },
    %{
      label: "Gemini 3.1 Pro Preview",
      model: "google/gemini-3.1-pro-preview",
      platform: "gemini",
      search_mode: :tools
    },
    %{
      label: "Claude Sonnet 4.6",
      model: "anthropic/claude-sonnet-4.6",
      platform: "claude",
      search_mode: :tools
    },
    %{
      label: "DeepSeek R1",
      model: "deepseek/deepseek-r1",
      platform: "deepseek",
      search_mode: :tools
    },
    %{
      label: "OpenRouter Auto",
      model: "openrouter/auto",
      platform: "openrouter",
      search_mode: :web_search_options
    }
  ]

  @spec source_kind() :: AutopublishAi.Api.VisibilityScan.source_kind()
  def source_kind, do: :verified

  @spec analyze(
          Site.t(),
          SiteBrandDocument.t(),
          [map()],
          VisibilityProject.t(),
          map(),
          Workspace.t()
        ) ::
          {:ok, map()} | {:error, term()}
  def analyze(
        %Site{} = site,
        %SiteBrandDocument{} = document,
        articles,
        %VisibilityProject{} = project,
        params,
        %Workspace{} = workspace
      ) do
    with {:ok, api_key} <- api_key(),
         {:ok, scan_runs} <-
           run_all_models(api_key, site, document, articles, project, params, workspace) do
      {:ok, combine_scan_runs(scan_runs, params)}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @spec run_all_models(
          String.t(),
          Site.t(),
          SiteBrandDocument.t(),
          [map()],
          VisibilityProject.t(),
          map(),
          Workspace.t()
        ) :: {:ok, [map()]} | {:error, term()}
  defp run_all_models(api_key, site, document, articles, project, params, workspace) do
    Enum.reduce_while(@scan_models, {:ok, []}, fn model_spec, {:ok, acc} ->
      case run_model_scan(
             api_key,
             site,
             document,
             articles,
             project,
             params,
             workspace,
             model_spec
           ) do
        {:ok, run} -> {:cont, {:ok, [run | acc]}}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
    |> case do
      {:ok, runs} -> {:ok, Enum.reverse(runs)}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec run_model_scan(
          String.t(),
          Site.t(),
          SiteBrandDocument.t(),
          [map()],
          VisibilityProject.t(),
          map(),
          Workspace.t(),
          map()
        ) :: {:ok, map()} | {:error, term()}
  defp run_model_scan(api_key, site, document, articles, project, params, _workspace, model_spec) do
    prompt_context =
      ReqLLM.Context.new([
        ReqLLM.Context.system(system_prompt()),
        ReqLLM.Context.user(
          Jason.encode!(user_prompt(site, document, articles, project, params, model_spec))
        )
      ])

    request_opts =
      [
        api_key: api_key,
        temperature: 0.2,
        response_format: %{type: "json_object"},
        app_referer: "http://localhost",
        app_title: "AutoPublish AI",
        openrouter_plugins: [%{id: "web"}],
        receive_timeout: 120_000
      ]

    case safe_generate_text(
           "openrouter:#{model_spec.model}",
           prompt_context,
           request_opts
         ) do
      {:ok, response} ->
        case decode_visibility_scan_payload(response) do
          {:ok, payload} when is_map(payload) ->
            if visibility_scan_payload_valid?(payload) do
              {:ok, normalize_run_result(payload, model_spec)}
            else
              {:error, :unexpected_visibility_scan_response}
            end

          {:ok, _payload} ->
            {:error, :unexpected_visibility_scan_response}

          {:error, reason} ->
            {:error, reason}
        end

      {:error, reason} ->
        normalize_visibility_scan_error(reason)
    end
  end

  @spec system_prompt() :: String.t()
  defp system_prompt do
    """
    You assess AI search visibility for an AI model API product.
    Focus on API docs, model pages, pricing, SDKs, endpoints, and onboarding.
    Return valid JSON only with keys latest_score, share_of_voice, recommendations,
    platform_breakdown, and citations.
    - latest_score: number from 0 to 100
    - share_of_voice: decimal from 0 to 1
    - recommendations: array of concise optimization steps
    - platform_breakdown: array of objects with platform and citations
    - citations: array of objects with platform, query, rank, mentioned_domain, cited_url,
      competitor_domain, sentiment, and action_hint
    """
  end

  @spec user_prompt(
          Site.t(),
          SiteBrandDocument.t(),
          [map()],
          VisibilityProject.t(),
          map(),
          map()
        ) :: map()
  defp user_prompt(site, document, articles, project, params, model_spec) do
    %{
      site_name: site.name,
      site_domain: site.primary_domain,
      product_category: "AI model API",
      product_focus: ["model pages", "API docs", "pricing", "SDKs", "endpoints"],
      brand_voice_hint: site.brand_voice,
      brand_overview: site.brand_overview,
      key_features: site.key_features,
      source_url: document.source_url,
      page_title: document.page_title,
      landing_page_excerpt: String.slice(document.content_markdown || "", 0, 4_000),
      article_titles: Enum.map(articles, & &1.title),
      brand_domain: project.brand_domain,
      locale: project.locale,
      keywords: project.keywords,
      competitor_domains: project.competitor_domains,
      scan_mode: "ranking_check",
      scan_query: scan_query(params),
      target_model: model_spec.label,
      target_platform: model_spec.platform,
      search_mode: search_mode_label(model_spec),
      search_enabled: search_enabled?(model_spec),
      ranking_targets: Enum.map(@scan_models, & &1.label)
    }
  end

  @spec search_enabled?(map()) :: boolean()
  defp search_enabled?(%{search_mode: search_mode}),
    do: search_mode in [:tools, :web_search_options]

  @spec search_mode_label(map()) :: String.t()
  defp search_mode_label(%{search_mode: search_mode})
       when search_mode in [:tools, :web_search_options],
       do: Atom.to_string(search_mode)

  defp search_mode_label(_model_spec), do: "none"

  @spec scan_query(map()) :: String.t()
  defp scan_query(params) do
    case trim_value(Map.get(params, "query")) do
      nil -> "AI model API"
      query -> query
    end
  end

  @spec trim_value(term()) :: String.t() | nil
  defp trim_value(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp trim_value(_value), do: nil

  @spec normalize_run_result(map(), map()) :: map()
  defp normalize_run_result(payload, model_spec) do
    payload
    |> normalize_payload()
    |> Map.put("model", model_spec.model)
    |> Map.put("label", model_spec.label)
    |> Map.put("platform", model_spec.platform)
    |> Map.put("search_enabled", search_enabled?(model_spec))
    |> Map.put("search_mode", search_mode_label(model_spec))
  end

  @spec combine_scan_runs([map()], map()) :: map()
  defp combine_scan_runs(scan_runs, params) do
    citations = combine_citations(scan_runs)
    recommendations = combine_recommendations(scan_runs)
    latest_scores = Enum.map(scan_runs, &Map.get(&1, "latest_score", 0.0))
    share_of_voice_values = Enum.map(scan_runs, &Map.get(&1, "share_of_voice", 0.0))

    platform_breakdown =
      case scan_runs do
        [first_run | _] -> Map.get(first_run, "platform_breakdown", [])
        _ -> []
      end

    %{
      "scan_mode" => if(length(scan_runs) > 1, do: "combined_runs", else: "latest_run"),
      "scan_query" => scan_query(params),
      "scan_runs" => scan_runs,
      "latest_score" => average_score(latest_scores),
      "share_of_voice" => average_score(share_of_voice_values),
      "recommendations" => recommendations,
      "platform_breakdown" => normalize_platform_breakdown(platform_breakdown),
      "citations" => citations
    }
  end

  @spec safe_generate_text(String.t(), ReqLLM.Context.t(), keyword()) ::
          {:ok, binary() | map()} | {:error, term()}
  defp safe_generate_text(model_spec, prompt_context, request_opts) do
    case ReqLlm.generate_text(model_spec, prompt_context, request_opts) do
      {:ok, body} -> {:ok, body}
      {:error, error} -> {:error, error}
    end
  rescue
    FunctionClauseError -> {:error, %Jason.DecodeError{data: "", position: 0, token: nil}}
  end

  @spec decode_visibility_scan_payload(binary() | map()) :: {:ok, map()} | {:error, term()}
  defp decode_visibility_scan_payload(payload) when is_map(payload), do: {:ok, payload}

  defp decode_visibility_scan_payload(payload) when is_binary(payload) do
    case String.trim(payload) do
      "" ->
        {:error, :unexpected_visibility_scan_response}

      trimmed ->
        case Jason.decode(trimmed) do
          {:ok, decoded} -> {:ok, decoded}
          {:error, error} -> {:error, error}
        end
    end
  end

  defp decode_visibility_scan_payload(_payload),
    do: {:error, :unexpected_visibility_scan_response}

  @spec normalize_visibility_scan_error(term()) :: {:error, term()}
  defp normalize_visibility_scan_error(%Jason.DecodeError{} = error), do: {:error, error}

  defp normalize_visibility_scan_error({:http_error, status, body}) when is_integer(status) do
    {:error, {:visibility_scan_http_error, status, body}}
  end

  defp normalize_visibility_scan_error(%ReqLLM.Error.API.JSONDecode{} = error) do
    {:error,
     %Jason.DecodeError{
       data: inspect(Map.get(error, :raw_response, "")),
       position: Map.get(error, :position, 0),
       token: nil
     }}
  end

  defp normalize_visibility_scan_error(%ReqLLM.Error.API.Request{status: status} = error)
       when is_integer(status) do
    {:error, {:visibility_scan_http_error, status, Map.get(error, :response_body)}}
  end

  defp normalize_visibility_scan_error(%ReqLLM.Error.API.Response{status: status} = error)
       when is_integer(status) do
    {:error, {:visibility_scan_http_error, status, Map.get(error, :response_body)}}
  end

  defp normalize_visibility_scan_error(%{status: status} = error) when is_integer(status) do
    {:error,
     {:visibility_scan_http_error, status,
      Map.get(error, :response_body) || Map.get(error, :body)}}
  end

  defp normalize_visibility_scan_error(_), do: {:error, :unexpected_visibility_scan_response}

  @spec visibility_scan_payload_valid?(map()) :: boolean()
  defp visibility_scan_payload_valid?(payload) do
    Enum.all?(
      ["latest_score", "share_of_voice", "recommendations", "platform_breakdown", "citations"],
      &Map.has_key?(payload, &1)
    )
  end

  @spec combine_recommendations([map()]) :: [String.t()]
  defp combine_recommendations(scan_runs) do
    scan_runs
    |> Enum.flat_map(&Map.get(&1, "recommendations", []))
    |> normalize_strings()
    |> Enum.reduce([], fn recommendation, acc ->
      if recommendation in acc do
        acc
      else
        acc ++ [recommendation]
      end
    end)
  end

  @spec combine_citations([map()]) :: [map()]
  defp combine_citations(scan_runs) do
    scan_runs
    |> Enum.flat_map(&Map.get(&1, "citations", []))
    |> Enum.reduce(%{}, fn citation, acc ->
      Map.put_new(acc, citation_dedup_key(citation), citation)
    end)
    |> Map.values()
    |> Enum.sort_by(fn citation ->
      {visibility_citation_rank(citation), visibility_citation_platform(citation),
       visibility_citation_url(citation)}
    end)
  end

  @spec citation_dedup_key(map()) :: String.t()
  defp citation_dedup_key(citation) do
    [
      visibility_citation_platform(citation),
      visibility_citation_query(citation),
      Integer.to_string(visibility_citation_rank(citation)),
      visibility_citation_mentioned_domain(citation),
      visibility_citation_url(citation)
    ]
    |> Enum.join("|")
  end

  @spec visibility_citation_platform(map()) :: String.t()
  defp visibility_citation_platform(citation) do
    citation
    |> Map.get("platform")
    |> normalize_text()
    |> String.downcase()
  end

  @spec visibility_citation_query(map()) :: String.t()
  defp visibility_citation_query(citation) do
    citation
    |> Map.get("query")
    |> normalize_text()
    |> String.downcase()
  end

  @spec visibility_citation_rank(map()) :: non_neg_integer()
  defp visibility_citation_rank(citation) do
    normalize_count(Map.get(citation, "rank"))
  end

  @spec visibility_citation_mentioned_domain(map()) :: String.t()
  defp visibility_citation_mentioned_domain(citation) do
    citation
    |> Map.get("mentioned_domain")
    |> normalize_text()
    |> String.downcase()
  end

  @spec visibility_citation_url(map()) :: String.t()
  defp visibility_citation_url(citation) do
    citation
    |> Map.get("cited_url")
    |> normalize_text()
    |> String.downcase()
  end

  @spec average_score([number()]) :: float()
  defp average_score([]), do: 0.0

  defp average_score(values) do
    values
    |> Enum.map(&normalize_float/1)
    |> Enum.sum()
    |> Kernel./(length(values))
    |> Float.round(2)
  end

  @spec normalize_float(term()) :: float()
  defp normalize_float(value) when is_integer(value), do: value * 1.0
  defp normalize_float(value) when is_float(value), do: value
  defp normalize_float(value) when is_binary(value), do: normalize_score(value)
  defp normalize_float(_value), do: 0.0

  @spec normalize_payload(map()) :: map()
  defp normalize_payload(payload) do
    %{
      "latest_score" => normalize_score(Map.get(payload, "latest_score", 0)),
      "share_of_voice" => normalize_ratio(Map.get(payload, "share_of_voice", 0)),
      "scan_mode" => normalize_text(Map.get(payload, "scan_mode", "latest_run")),
      "scan_query" => normalize_text(Map.get(payload, "scan_query", "")),
      "recommendations" => normalize_strings(Map.get(payload, "recommendations", [])),
      "platform_breakdown" =>
        normalize_platform_breakdown(Map.get(payload, "platform_breakdown", [])),
      "citations" => normalize_citations(Map.get(payload, "citations", [])),
      "scan_runs" => normalize_scan_runs(Map.get(payload, "scan_runs", []))
    }
  end

  @spec normalize_strings(term()) :: [String.t()]
  defp normalize_strings(values) when is_list(values) do
    values
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_strings(_values), do: []

  @spec normalize_score(term()) :: float()
  defp normalize_score(value) when is_integer(value), do: value * 1.0

  defp normalize_score(value) when is_float(value), do: value

  defp normalize_score(value) when is_binary(value) do
    case Float.parse(value) do
      {parsed, ""} -> parsed
      _ -> 0.0
    end
  end

  defp normalize_score(_value), do: 0.0

  @spec normalize_ratio(term()) :: float()
  defp normalize_ratio(value) when is_integer(value), do: value * 1.0

  defp normalize_ratio(value) when is_float(value), do: value

  defp normalize_ratio(value) when is_binary(value) do
    case Float.parse(value) do
      {parsed, ""} -> parsed
      _ -> 0.0
    end
  end

  defp normalize_ratio(_value), do: 0.0

  @spec normalize_platform_breakdown(term()) :: [map()]
  defp normalize_platform_breakdown(values) when is_list(values) do
    values
    |> Enum.map(fn
      %{"platform" => platform, "citations" => citations} ->
        %{"platform" => normalize_text(platform), "citations" => normalize_count(citations)}

      %{platform: platform, citations: citations} ->
        %{"platform" => normalize_text(platform), "citations" => normalize_count(citations)}

      _ ->
        nil
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_platform_breakdown(_values), do: []

  @spec normalize_citations(term()) :: [map()]
  defp normalize_citations(values) when is_list(values) do
    values
    |> Enum.map(fn
      %{
        "platform" => platform,
        "query" => query,
        "rank" => rank,
        "mentioned_domain" => mentioned_domain,
        "cited_url" => cited_url,
        "competitor_domain" => competitor_domain,
        "sentiment" => sentiment,
        "action_hint" => action_hint
      } ->
        %{
          "platform" => normalize_text(platform),
          "query" => normalize_text(query),
          "rank" => normalize_count(rank),
          "mentioned_domain" => normalize_text(mentioned_domain),
          "cited_url" => normalize_text(cited_url),
          "competitor_domain" => normalize_text(competitor_domain),
          "sentiment" => normalize_text(sentiment),
          "action_hint" => normalize_text(action_hint)
        }

      %{
        platform: platform,
        query: query,
        rank: rank,
        mentioned_domain: mentioned_domain,
        cited_url: cited_url,
        competitor_domain: competitor_domain,
        sentiment: sentiment,
        action_hint: action_hint
      } ->
        %{
          "platform" => to_string(platform),
          "query" => to_string(query),
          "rank" => normalize_count(rank),
          "mentioned_domain" => to_string(mentioned_domain),
          "cited_url" => to_string(cited_url),
          "competitor_domain" => to_string(competitor_domain),
          "sentiment" => to_string(sentiment),
          "action_hint" => to_string(action_hint)
        }

      _ ->
        nil
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_citations(_values), do: []

  @spec normalize_scan_runs(term()) :: [map()]
  defp normalize_scan_runs(values) when is_list(values) do
    values
    |> Enum.map(fn
      %{} = run ->
        %{
          "model" => normalize_text(Map.get(run, "model", "")),
          "label" => normalize_text(Map.get(run, "label", Map.get(run, "model", ""))),
          "platform" => normalize_text(Map.get(run, "platform", "")),
          "search_enabled" => Map.get(run, "search_enabled", false),
          "search_mode" => normalize_text(Map.get(run, "search_mode", "none")),
          "latest_score" => normalize_score(Map.get(run, "latest_score", 0)),
          "share_of_voice" => normalize_ratio(Map.get(run, "share_of_voice", 0)),
          "recommendations" => normalize_strings(Map.get(run, "recommendations", [])),
          "platform_breakdown" =>
            normalize_platform_breakdown(Map.get(run, "platform_breakdown", [])),
          "citations" => normalize_citations(Map.get(run, "citations", []))
        }

      _other ->
        nil
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_scan_runs(_values), do: []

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

defmodule AutopublishAi.Api.VisibilityScan.TestFixture do
  @moduledoc false

  @behaviour AutopublishAi.Api.VisibilityScan

  @scan_runs [
    %{
      "model" => "openai/gpt-5.4-mini",
      "label" => "ChatGPT 5.4 mini",
      "platform" => "chatgpt",
      "search_enabled" => true,
      "search_mode" => "tools",
      "latest_score" => 84.0,
      "share_of_voice" => 0.36,
      "recommendations" => ["Increase schema coverage"],
      "platform_breakdown" => [%{"platform" => "chatgpt", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "chatgpt",
          "query" => "AI model API",
          "rank" => 1,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/chatgpt/1",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Tighten the docs schema"
        }
      ]
    },
    %{
      "model" => "perplexity/sonar-pro-search",
      "label" => "Perplexity Sonar Pro Search",
      "platform" => "perplexity",
      "search_enabled" => true,
      "search_mode" => "web_search_options",
      "latest_score" => 80.0,
      "share_of_voice" => 0.34,
      "recommendations" => ["Improve FAQ snippets"],
      "platform_breakdown" => [%{"platform" => "perplexity", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "perplexity",
          "query" => "AI model API",
          "rank" => 2,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/perplexity/2",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Add concise pricing and API comparison tables"
        }
      ]
    },
    %{
      "model" => "google/gemini-3.1-pro-preview",
      "label" => "Gemini 3.1 Pro Preview",
      "platform" => "gemini",
      "search_enabled" => true,
      "search_mode" => "tools",
      "latest_score" => 78.0,
      "share_of_voice" => 0.3,
      "recommendations" => ["Strengthen onboarding pages"],
      "platform_breakdown" => [%{"platform" => "gemini", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "gemini",
          "query" => "AI model API",
          "rank" => 3,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/gemini/3",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Add more getting-started examples"
        }
      ]
    },
    %{
      "model" => "anthropic/claude-sonnet-4.6",
      "label" => "Claude Sonnet 4.6",
      "platform" => "claude",
      "search_enabled" => true,
      "search_mode" => "tools",
      "latest_score" => 77.0,
      "share_of_voice" => 0.28,
      "recommendations" => ["Highlight latency and cost"],
      "platform_breakdown" => [%{"platform" => "claude", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "claude",
          "query" => "AI model API",
          "rank" => 1,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/claude/1",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Add a guided quickstart"
        }
      ]
    },
    %{
      "model" => "deepseek/deepseek-r1",
      "label" => "DeepSeek R1",
      "platform" => "deepseek",
      "search_enabled" => true,
      "search_mode" => "tools",
      "latest_score" => 76.0,
      "share_of_voice" => 0.26,
      "recommendations" => ["Clarify model access tiers"],
      "platform_breakdown" => [%{"platform" => "deepseek", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "deepseek",
          "query" => "AI model API",
          "rank" => 1,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/deepseek/1",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Surface latency and cost advantages"
        }
      ]
    },
    %{
      "model" => "openrouter/auto",
      "label" => "OpenRouter Auto",
      "platform" => "openrouter",
      "search_enabled" => true,
      "search_mode" => "web_search_options",
      "latest_score" => 74.0,
      "share_of_voice" => 0.24,
      "recommendations" => ["Keep the comparison tables current"],
      "platform_breakdown" => [%{"platform" => "openrouter", "citations" => 1}],
      "citations" => [
        %{
          "platform" => "openrouter",
          "query" => "AI model API",
          "rank" => 1,
          "mentioned_domain" => "example.com",
          "cited_url" => "https://example.com/openrouter/1",
          "competitor_domain" => "",
          "sentiment" => "positive",
          "action_hint" => "Call out the cheapest frontier model tier"
        }
      ]
    }
  ]

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.Workspace

  @spec source_kind() :: AutopublishAi.Api.VisibilityScan.source_kind()
  def source_kind, do: :fixture

  @spec analyze(
          Site.t(),
          SiteBrandDocument.t(),
          [map()],
          VisibilityProject.t(),
          map(),
          Workspace.t()
        ) ::
          {:ok, map()}
  def analyze(
        %Site{} = site,
        _document,
        _articles,
        %VisibilityProject{} = project,
        _params,
        _workspace
      ) do
    {:ok,
     %{
       "scan_mode" => "combined_runs",
       "scan_query" => "AI model API",
       "scan_runs" => @scan_runs,
       "latest_score" => 72.5,
       "share_of_voice" => 0.31,
       "recommendations" => ["Increase schema coverage", "Improve FAQ snippets"],
       "platform_breakdown" => [
         %{"platform" => "chatgpt", "citations" => 1},
         %{"platform" => "gemini", "citations" => 1},
         %{"platform" => "perplexity", "citations" => 1}
       ],
       "citations" => [
         %{
           "platform" => "chatgpt",
           "query" => "AI model API",
           "rank" => 1,
           "mentioned_domain" => project.brand_domain || site.primary_domain,
           "cited_url" => "https://#{project.brand_domain || site.primary_domain}/api/docs",
           "competitor_domain" => "",
           "sentiment" => "positive",
           "action_hint" => "Tighten the docs schema"
         },
         %{
           "platform" => "gemini",
           "query" => "AI model API",
           "rank" => 2,
           "mentioned_domain" => project.brand_domain || site.primary_domain,
           "cited_url" => "https://#{project.brand_domain || site.primary_domain}/api/pricing",
           "competitor_domain" => "",
           "sentiment" => "positive",
           "action_hint" => "Improve FAQ snippets"
         },
         %{
           "platform" => "perplexity",
           "query" => "AI model API",
           "rank" => 3,
           "mentioned_domain" => project.brand_domain || site.primary_domain,
           "cited_url" => "https://#{project.brand_domain || site.primary_domain}/api/models",
           "competitor_domain" => "",
           "sentiment" => "positive",
           "action_hint" => "Expand the model catalog page"
         }
       ]
     }}
  end
end
