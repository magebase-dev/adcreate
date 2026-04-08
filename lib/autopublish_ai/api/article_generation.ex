defmodule AutopublishAi.Api.ArticleGeneration do
  @moduledoc "Article generation provider resolution and OpenRouter defaults."

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Billing.Plans

  @free_plan_model "xiaomi/mimo-v2-flash"
  @starter_plan_model "minimax/minimax-m2.7"
  @advanced_default_model "openai/gpt-5.4"
  @backup_model "gemini-3-flash-preview"
  @advanced_plan_models [
    "openai/gpt-5.4",
    "openai/gpt-5.3-codex",
    "anthropic/claude-sonnet-4.6",
    "google/gemini-3.1-pro-preview"
  ]
  @no_fallback_job_types ["rewrite_article"]
  @all_models [@free_plan_model, @starter_plan_model] ++ @advanced_plan_models
  @model_plan_labels %{
    @free_plan_model => "Free",
    @starter_plan_model => "Starter",
    "openai/gpt-5.4" => "Pro",
    "openai/gpt-5.3-codex" => "Pro",
    "anthropic/claude-sonnet-4.6" => "Pro",
    "google/gemini-3.1-pro-preview" => "Pro"
  }
  @fallbackable_statuses [401, 402, 403, 408, 409, 429, 500, 502, 503, 504]

  @callback generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
              {:ok, map()} | {:error, term()}

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :article_generation_provider,
      AutopublishAi.Api.ArticleGeneration.OpenRouter
    )
  end

  @spec backup_provider() :: module()
  def backup_provider do
    Application.get_env(
      :autopublish_ai,
      :article_generation_backup_provider,
      AutopublishAi.Api.ArticleGeneration.Gemini
    )
  end

  @spec available_models() :: [String.t()]
  def available_models, do: @all_models

  @spec model_plan_label(String.t()) :: String.t()
  def model_plan_label(model), do: Map.fetch!(@model_plan_labels, model)

  @spec available_models_for_plan(String.t() | nil) :: [String.t()]
  def available_models_for_plan(plan_key) do
    Plans.models_for_plan(plan_key)
  end

  @spec default_model() :: String.t()
  def default_model, do: @advanced_default_model

  @spec backup_model() :: String.t()
  def backup_model, do: @backup_model

  @spec default_model_for_plan(String.t() | nil) :: String.t()
  def default_model_for_plan("free"), do: @free_plan_model
  def default_model_for_plan("starter"), do: @starter_plan_model
  def default_model_for_plan("pro"), do: @advanced_default_model
  def default_model_for_plan("scale"), do: @advanced_default_model
  def default_model_for_plan(_plan_key), do: @advanced_default_model

  @spec resolve_model(Workspace.t()) :: String.t()
  def resolve_model(workspace), do: resolve_model(workspace, nil)

  @spec resolve_model(Workspace.t(), String.t() | nil) :: String.t()
  def resolve_model(%Workspace{plan_key: plan_key, settings: settings}, requested_model) do
    allowed_models = available_models_for_plan(plan_key)

    candidate =
      normalize_model(requested_model) || normalize_model(Map.get(settings || %{}, "ai_model"))

    case candidate do
      nil ->
        default_model_for_plan(plan_key)

      model ->
        if Enum.member?(allowed_models, model) do
          model
        else
          raise "unsupported OpenRouter model for #{plan_key} plan: #{model}"
        end
    end
  end

  @spec generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          {:ok, map()} | {:error, term()}
  def generate(workspace, site, article, job_type, params, model) do
    case provider().generate(workspace, site, article, job_type, params, model) do
      {:ok, generation} ->
        {:ok, generation}

      {:error, reason} ->
        if fallbackable_error?(reason) and fallback_enabled_for?(job_type) do
          backup_provider().generate(
            workspace,
            site,
            article,
            job_type,
            params,
            backup_model()
          )
        else
          {:error, reason}
        end
    end
  end

  @spec fallback_enabled_for?(String.t()) :: boolean()
  defp fallback_enabled_for?(job_type), do: job_type not in @no_fallback_job_types

  @spec fallbackable_error?(term()) :: boolean()
  defp fallbackable_error?(:missing_openrouter_api_key), do: true
  defp fallbackable_error?(:missing_gemini_api_key), do: true

  defp fallbackable_error?({:openrouter_http_error, status, _body})
       when status in @fallbackable_statuses,
       do: true

  defp fallbackable_error?({:gemini_http_error, status, _body})
       when status in @fallbackable_statuses,
       do: true

  defp fallbackable_error?(_reason), do: false

  @spec normalize_model(String.t() | nil) :: String.t() | nil
  defp normalize_model(model) when is_binary(model) do
    case String.trim(model) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_model(_model), do: nil
end

defmodule AutopublishAi.Api.ArticleGeneration.OpenRouter do
  @moduledoc false

  @behaviour AutopublishAi.Api.ArticleGeneration

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace

  @spec generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          {:ok, map()} | {:error, term()}
  def generate(workspace, site, article, job_type, params, model) do
    AutopublishAi.Api.ArticleGeneration.OpenAiCompatible.generate(
      req_llm_model: "openrouter:#{model}",
      api_key_env: "OPENROUTER_API_KEY",
      provider_name: "openrouter",
      error_tag: :openrouter_http_error,
      workspace: workspace,
      site: site,
      article: article,
      job_type: job_type,
      params: params,
      model: model,
      receive_timeout: 120_000
    )
  end
end

defmodule AutopublishAi.Api.ArticleGeneration.Gemini do
  @moduledoc false

  @behaviour AutopublishAi.Api.ArticleGeneration

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace

  @spec generate(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          {:ok, map()} | {:error, term()}
  def generate(workspace, site, article, job_type, params, model) do
    AutopublishAi.Api.ArticleGeneration.OpenAiCompatible.generate(
      req_llm_model: "google:#{model}",
      api_key_env: ["GEMINI_API_KEY", "GOOGLE_API_KEY"],
      provider_name: "gemini",
      error_tag: :gemini_http_error,
      workspace: workspace,
      site: site,
      article: article,
      job_type: job_type,
      params: params,
      model: model,
      receive_timeout: 120_000
    )
  end
end

defmodule AutopublishAi.Api.ArticleGeneration.OpenAiCompatible do
  @moduledoc false

  import Ecto.Query

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  @spec generate(keyword()) :: {:ok, map()} | {:error, term()}
  def generate(options) do
    api_key_env = Keyword.fetch!(options, :api_key_env)
    provider_name = Keyword.fetch!(options, :provider_name)
    error_tag = Keyword.fetch!(options, :error_tag)
    workspace = Keyword.fetch!(options, :workspace)
    site = Keyword.fetch!(options, :site)
    article = Keyword.fetch!(options, :article)
    job_type = Keyword.fetch!(options, :job_type)
    params = Keyword.fetch!(options, :params)
    model = Keyword.fetch!(options, :model)
    req_llm_model = Keyword.fetch!(options, :req_llm_model)
    receive_timeout = Keyword.get(options, :receive_timeout, 120_000)

    prompt_snapshot = prompt_snapshot(workspace, site, article, job_type, params, model)

    prompt_context =
      ReqLLM.Context.new([
        ReqLLM.Context.system(system_prompt()),
        ReqLLM.Context.user(user_prompt(prompt_snapshot))
      ])

    with {:ok, api_key} <- api_key(api_key_env),
         request_options =
           [
             api_key: api_key,
             temperature: 0.4,
             receive_timeout: receive_timeout
           ] ++ attribution_options(provider_name),
         {:ok, output} <-
           AutopublishAi.Api.ReqLlm.generate_object(
             req_llm_model,
             prompt_context,
             output_schema(job_type),
             request_options
           ) do
      {:ok,
       %{
         provider: provider_name,
         provider_model: model,
         prompt_snapshot: prompt_snapshot,
         output: output
       }}
    else
      {:error, {:http_error, status, body}} -> {:error, {error_tag, status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec api_key(String.t() | [String.t()]) :: {:ok, String.t()} | {:error, atom()}
  defp api_key(env_var) when is_list(env_var) do
    case Enum.find(env_var, &(not is_nil(System.get_env(&1)) and System.get_env(&1) != "")) do
      nil -> {:error, missing_api_key_error(List.first(env_var))}
      found -> {:ok, System.get_env(found)}
    end
  end

  defp api_key(env_var) when is_binary(env_var) do
    case System.get_env(env_var) do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, missing_api_key_error(env_var)}
    end
  end

  @spec missing_api_key_error(String.t()) :: atom()
  defp missing_api_key_error(env_var) do
    case String.upcase(env_var) do
      "OPENROUTER_API_KEY" -> :missing_openrouter_api_key
      "GEMINI_API_KEY" -> :missing_gemini_api_key
      "GOOGLE_API_KEY" -> :missing_gemini_api_key
      other -> String.to_atom("missing_" <> String.downcase(other))
    end
  end

  @spec attribution_options(String.t()) :: keyword()
  defp attribution_options("openrouter") do
    [app_referer: "http://localhost", app_title: "AutoPublish AI"]
  end

  defp attribution_options(_provider_name), do: []

  @spec system_prompt() :: String.t()
  defp system_prompt do
    """
    You write structured SEO blog content for an editorial workflow.
    Return valid JSON only. Do not wrap the JSON in markdown fences.
    """
  end

  @spec user_prompt(map()) :: String.t()
  defp user_prompt(prompt_snapshot) do
    base = Jason.encode!(prompt_snapshot)
    target_word_count = Map.get(prompt_snapshot, "target_word_count")

    target_wording =
      if is_integer(target_word_count) and target_word_count > 0 do
        " Write a full-length article of about #{target_word_count} words. Do not return a summary, excerpt, or outline. Expand the piece with substantive sections until it reaches the requested length."
      else
        ""
      end

    rewrite_target_wording =
      if is_integer(target_word_count) and target_word_count > 0 do
        " The rewritten draft_markdown must be a full-length article of about #{target_word_count} words."
      else
        ""
      end

    case Map.get(prompt_snapshot, "job_type") do
      "generate_outline" ->
        base <> "\n\nReturn JSON with an outline array of headings."

      "generate_draft" ->
        base <>
          "\n\nReturn JSON with draft_markdown, meta_title, meta_description, seo_score, faq_schema_json, and article_schema_json. The draft_markdown must use the primary_keyword and naturally weave in relevant phrases from related_keywords without keyword stuffing. Write for article_locale readers and optimize the SEO intent for article_country." <>
          target_wording

      "rewrite_article" ->
        base <>
          "\n\nReturn JSON with draft_markdown, meta_title, meta_description, seo_score, faq_schema_json, and article_schema_json. The rewritten draft_markdown must preserve readability while naturally incorporating phrases from related_keywords where they fit. Keep the article aligned with article_locale and article_country." <>
          rewrite_target_wording <>
          target_wording

      "regenerate_section" ->
        base <> "\n\nReturn JSON with section and content."

      "seo_pass" ->
        base <>
          "\n\nReturn JSON with seo_score, meta_title, meta_description, faq_schema_json, and article_schema_json."

      _ ->
        base <> "\n\nReturn JSON with a completed status object."
    end
  end

  @spec prompt_snapshot(Workspace.t(), Site.t(), Article.t(), String.t(), map(), String.t()) ::
          map()
  defp prompt_snapshot(workspace, site, article, job_type, params, model) do
    target_word_count =
      case Map.get(params, "target_word_count") || Map.get(params, "targetWordCount") do
        value when is_integer(value) and value > 0 ->
          value

        value when is_binary(value) ->
          case Integer.parse(value) do
            {parsed, ""} when parsed > 0 -> parsed
            _ -> article.target_word_count || 2000
          end

        _ ->
          article.target_word_count || 2000
      end

    %{
      "job_type" => job_type,
      "model" => model,
      "workspace_plan" => workspace.plan_key,
      "site_name" => site.name,
      "site_domain" => site.primary_domain,
      "article_id" => article.id,
      "article_title" => article.title,
      "article_language" => article.language,
      "article_country" => article.country,
      "article_locale" => article.locale,
      "primary_keyword" =>
        Map.get(params, "primary_keyword") || Map.get(params, "primaryKeyword") || article.title,
      "target_word_count" => target_word_count,
      "related_keywords" => related_keywords(site.id),
      "landing_page_context" => landing_page_context(site.id),
      "brand_voice" => site.brand_voice,
      "params" => Map.drop(params, ["_csrf_token"])
    }
  end

  @spec output_schema(String.t()) :: keyword()
  defp output_schema("generate_outline") do
    [outline: [type: {:list, :string}, required: true]]
  end

  defp output_schema("generate_draft"), do: article_output_schema(true)
  defp output_schema("rewrite_article"), do: article_output_schema(true)
  defp output_schema("seo_pass"), do: article_output_schema(false)

  defp output_schema("regenerate_section") do
    [
      section: [type: :string, required: true],
      content: [type: :string, required: true]
    ]
  end

  defp output_schema(_job_type) do
    [status: [type: :string, required: true]]
  end

  @spec article_output_schema(boolean()) :: keyword()
  defp article_output_schema(required_draft_markdown) do
    draft_markdown_schema =
      if required_draft_markdown,
        do: Keyword.put([type: :string], :required, true),
        else: [type: :string]

    [
      draft_markdown: draft_markdown_schema,
      meta_title: [type: :string, required: true],
      meta_description: [type: :string, required: true],
      seo_score: [type: :integer, required: true],
      faq_schema_json: [type: :map, required: true],
      article_schema_json: [type: :map, required: true]
    ]
  end

  @spec related_keywords(Ecto.UUID.t()) :: [String.t()]
  defp related_keywords(site_id) do
    from(row in KeywordResearchRow,
      where: row.site_id == ^site_id,
      order_by: [desc: row.priority_score, asc: row.keyword],
      limit: 12,
      select: row.keyword
    )
    |> Repo.all()
  end

  @spec landing_page_context(Ecto.UUID.t()) :: String.t() | nil
  defp landing_page_context(site_id) do
    case Repo.one(
           from(document in SiteBrandDocument,
             where: document.site_id == ^site_id,
             order_by: [desc: document.scraped_at],
             limit: 1,
             select: document.content_markdown
           )
         ) do
      nil -> nil
      markdown -> String.slice(markdown, 0, 2_000)
    end
  end
end
