defmodule AutopublishAi.Api.BrandKeywordResearch do
  @moduledoc false

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument

  @callback suggest(Site.t(), SiteBrandDocument.t(), pos_integer(), String.t(), [String.t()]) ::
              {:ok, %{seed_keywords: [String.t()], llm_keywords: [String.t()]}} | {:error, term()}

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :brand_keyword_research_provider,
      AutopublishAi.Api.BrandKeywordResearch.OpenRouter
    )
  end

  @spec suggest(Site.t(), SiteBrandDocument.t(), pos_integer(), String.t(), [String.t()]) ::
          {:ok, %{seed_keywords: [String.t()], llm_keywords: [String.t()]}} | {:error, term()}
  def suggest(site, document, page_number, locale, existing_keywords) do
    provider().suggest(site, document, page_number, locale, existing_keywords)
  end
end

defmodule AutopublishAi.Api.BrandKeywordResearch.OpenRouter do
  @moduledoc false

  @behaviour AutopublishAi.Api.BrandKeywordResearch

  alias AutopublishAi.Api.ReqLlm

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument

  @model "stepfun/step-3.5-flash"

  @spec suggest(Site.t(), SiteBrandDocument.t(), pos_integer(), String.t(), [String.t()]) ::
          {:ok, %{seed_keywords: [String.t()], llm_keywords: [String.t()]}} | {:error, term()}
  def suggest(
        %Site{} = site,
        %SiteBrandDocument{} = document,
        page_number,
        locale,
        existing_keywords
      ) do
    prompt_context =
      ReqLLM.Context.new([
        ReqLLM.Context.system(system_prompt()),
        ReqLLM.Context.user(
          Jason.encode!(%{
            task:
              "Generate branded SEO keyword opportunities for the next page of research results.",
            page_number: page_number,
            locale: locale,
            site_name: site.name,
            site_domain: site.primary_domain,
            landing_page_url: document.source_url,
            existing_keywords: existing_keywords,
            landing_page_markdown_excerpt: String.slice(document.content_markdown || "", 0, 8_000)
          })
        )
      ])

    output_schema = [
      seed_keywords: [type: {:list, :string}, required: true],
      llm_keywords: [type: {:list, :string}, required: true]
    ]

    with {:ok, api_key} <- api_key(),
         {:ok, suggestions} <-
           ReqLlm.generate_object(
             "openrouter:#{@model}",
             prompt_context,
             output_schema,
             api_key: api_key,
             temperature: 0.4,
             app_referer: "https://autopublishai.com",
             app_title: "AutoPublish AI",
             receive_timeout: 60_000
           ) do
      {:ok,
       %{
         seed_keywords: keyword_list(Map.get(suggestions, "seed_keywords", [])),
         llm_keywords: keyword_list(Map.get(suggestions, "llm_keywords", []))
       }}
    else
      {:error, {:http_error, status, body}} -> {:error, {:brand_keyword_http_error, status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec system_prompt() :: String.t()
  defp system_prompt do
    """
    You generate page-based keyword research for SEO.
    Return valid JSON only with keys seed_keywords and llm_keywords.
    - seed_keywords: 8 short search phrases suitable for Google autocomplete expansion
    - llm_keywords: 12 longer-tail or adjacent branded search opportunities
    - never repeat any keyword from existing_keywords
    - focus on commercially relevant, reader-useful topics that match the landing page
    """
  end

  @spec keyword_list(term()) :: [String.t()]
  defp keyword_list(values) when is_list(values) do
    values
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp keyword_list(_values), do: []

  @spec api_key() :: {:ok, String.t()} | {:error, :missing_openrouter_api_key}
  defp api_key do
    case System.get_env("OPENROUTER_API_KEY") do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, :missing_openrouter_api_key}
    end
  end
end
