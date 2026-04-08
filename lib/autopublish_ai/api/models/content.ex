defmodule AutopublishAi.Api.Models.Site do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "sites" do
    field :workspace_id, :binary_id
    field :tenant, :string
    field :name, :string
    field :slug, :string
    field :primary_domain, :string
    field :landing_page_url, :string
    field :brand_name, :string
    field :brand_overview, :string
    field :key_features, :string
    field :brand_source_url, :string
    field :cms_type, :string
    field :default_language, :string
    field :brand_voice, :string
    field :region, :string
    field :status, :string
    field :onboarding_status, :string
    field :onboarding_completed_at, :utc_datetime_usec
    field :last_scraped_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :tenant,
      :name,
      :slug,
      :primary_domain,
      :landing_page_url,
      :brand_name,
      :brand_overview,
      :key_features,
      :brand_source_url,
      :cms_type,
      :default_language,
      :brand_voice,
      :region,
      :status,
      :onboarding_status,
      :onboarding_completed_at,
      :last_scraped_at
    ])
    |> validate_required([
      :workspace_id,
      :tenant,
      :name,
      :primary_domain,
      :cms_type,
      :default_language,
      :region,
      :status
    ])
    |> validate_optional_url(:landing_page_url)
    |> validate_optional_url(:brand_source_url)
    |> unique_constraint([:workspace_id, :primary_domain])
    |> unique_constraint(:slug)
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :tenant,
      :name,
      :slug,
      :primary_domain,
      :landing_page_url,
      :brand_name,
      :brand_overview,
      :key_features,
      :brand_source_url,
      :cms_type,
      :default_language,
      :brand_voice,
      :region,
      :status,
      :onboarding_status,
      :onboarding_completed_at,
      :last_scraped_at
    ])
    |> validate_required([
      :tenant,
      :name,
      :primary_domain,
      :cms_type,
      :default_language,
      :region,
      :status
    ])
    |> validate_optional_url(:landing_page_url)
    |> validate_optional_url(:brand_source_url)
    |> unique_constraint(:slug)
  end

  @spec validate_optional_url(Ecto.Changeset.t(), atom()) :: Ecto.Changeset.t()
  defp validate_optional_url(changeset, field) do
    case get_change(changeset, field) do
      nil ->
        changeset

      value when value == "" ->
        changeset

      value when is_binary(value) ->
        if valid_http_url?(value) do
          changeset
        else
          add_error(changeset, field, "must be a valid http or https URL")
        end

      _other ->
        add_error(changeset, field, "must be a valid http or https URL")
    end
  end

  @spec valid_http_url?(String.t()) :: boolean()
  defp valid_http_url?(value) when is_binary(value) do
    case URI.parse(String.trim(value)) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
        true

      _ ->
        false
    end
  end

  defp valid_http_url?(_value), do: false
end

defmodule AutopublishAi.Api.Models.SiteSitemap do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "site_sitemaps" do
    field :site_id, :binary_id
    field :url, :string
    field :last_imported_at, :utc_datetime_usec
    field :status, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:site_id, :url, :last_imported_at, :status])
    |> validate_required([:site_id, :url, :status])
  end
end

defmodule AutopublishAi.Api.Models.CmsConnection do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "cms_connections" do
    field :site_id, :binary_id
    field :provider, :string
    field :base_url, :string
    field :provider_account_id, :string
    field :label, :string
    field :encrypted_credentials, :map
    field :oauth_access_token, :string
    field :oauth_refresh_token, :string
    field :oauth_expires_at, :utc_datetime_usec
    field :webhook_secret, :string
    field :default_author, :string
    field :default_status, :string
    field :default_categories, :map
    field :last_verified_at, :utc_datetime_usec
    field :status, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :provider,
      :base_url,
      :provider_account_id,
      :label,
      :encrypted_credentials,
      :oauth_access_token,
      :oauth_refresh_token,
      :oauth_expires_at,
      :webhook_secret,
      :default_author,
      :default_status,
      :default_categories,
      :last_verified_at,
      :status
    ])
    |> validate_required([
      :site_id,
      :provider,
      :encrypted_credentials,
      :default_status,
      :default_categories,
      :status
    ])
    |> unique_constraint([:site_id, :provider])
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :provider_account_id,
      :label,
      :base_url,
      :encrypted_credentials,
      :oauth_access_token,
      :oauth_refresh_token,
      :oauth_expires_at,
      :webhook_secret,
      :default_author,
      :default_status,
      :default_categories,
      :last_verified_at,
      :status
    ])
  end
end

defmodule AutopublishAi.Api.Models.KeywordResearchRow do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "keyword_research_rows" do
    field :site_id, :binary_id
    field :seed_keyword, :string
    field :keyword, :string
    field :cluster, :string
    field :intent, :string
    field :difficulty, :integer
    field :volume, :integer
    field :priority_score, :integer
    field :page_number, :integer
    field :locale, :string
    field :source, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :seed_keyword,
      :keyword,
      :cluster,
      :intent,
      :difficulty,
      :volume,
      :priority_score,
      :page_number,
      :locale,
      :source
    ])
    |> validate_required([
      :site_id,
      :seed_keyword,
      :keyword,
      :difficulty,
      :volume,
      :priority_score,
      :locale,
      :source
    ])
  end
end

defmodule AutopublishAi.Api.Models.SiteBrandDocument do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "site_brand_documents" do
    field :site_id, :binary_id
    field :source_url, :string
    field :page_title, :string
    field :source_html, :string
    field :content_markdown, :string
    field :content_text, :string
    field :status, :string
    field :chunk_count, :integer
    field :scraped_at, :utc_datetime_usec
    field :embedded_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :source_url,
      :page_title,
      :source_html,
      :content_markdown,
      :content_text,
      :status,
      :chunk_count,
      :scraped_at,
      :embedded_at
    ])
    |> validate_required([
      :site_id,
      :source_url,
      :content_markdown,
      :content_text,
      :status,
      :chunk_count,
      :scraped_at
    ])
  end
end

defmodule AutopublishAi.Api.Models.SiteBrandEmbedding do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "site_brand_embeddings" do
    field :site_id, :binary_id
    field :site_brand_document_id, :binary_id
    field :chunk_index, :integer
    field :content_text, :string
    field :token_count, :integer
    field :embedding, Pgvector.Ecto.Vector

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :site_brand_document_id,
      :chunk_index,
      :content_text,
      :token_count,
      :embedding
    ])
    |> validate_required([
      :site_id,
      :site_brand_document_id,
      :chunk_index,
      :content_text,
      :token_count,
      :embedding
    ])
  end
end

defmodule AutopublishAi.Api.Models.ContentBrief do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "content_briefs" do
    field :site_id, :binary_id
    field :primary_keyword, :string
    field :secondary_keywords, :map
    field :audience, :string
    field :angle, :string
    field :tone, :string
    field :references, :map
    field :status, :string
    field :created_by_user_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :primary_keyword,
      :secondary_keywords,
      :audience,
      :angle,
      :tone,
      :references,
      :status,
      :created_by_user_id
    ])
    |> validate_required([:site_id, :primary_keyword, :secondary_keywords, :references, :status])
  end
end

defmodule AutopublishAi.Api.Models.YouTubeSource do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "youtube_sources" do
    field :site_id, :binary_id
    field :video_id, :string
    field :url, :string
    field :title, :string
    field :channel_name, :string
    field :transcript, :string
    field :detected_language, :string
    field :status, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :video_id,
      :url,
      :title,
      :channel_name,
      :transcript,
      :detected_language,
      :status
    ])
    |> validate_required([:site_id, :video_id, :url, :status])
  end
end

defmodule AutopublishAi.Api.Models.Article do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "articles" do
    field :site_id, :binary_id
    field :tenant, :string
    field :brief_id, :binary_id
    field :youtube_source_id, :binary_id
    field :bulk_generation_job_id, :binary_id
    field :created_by_user_id, :binary_id
    field :title, :string
    field :slug, :string
    field :language, :string
    field :country, :string
    field :locale, :string
    field :status, :string
    field :source_type, :string
    field :keywords, {:array, :string}
    field :target_word_count, :integer
    field :generation_model, :string
    field :images_per_article, :integer, default: 1
    field :visual_source, :string, default: "ai"
    field :content_markdown, :string
    field :content_html, :string
    field :word_count, :integer
    field :seo_score, :integer
    field :meta_title, :string
    field :meta_description, :string
    field :faq_schema_json, :map
    field :article_schema_json, :map
    field :external_url, :string
    field :published_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :tenant,
      :brief_id,
      :youtube_source_id,
      :bulk_generation_job_id,
      :created_by_user_id,
      :title,
      :slug,
      :language,
      :country,
      :locale,
      :status,
      :source_type,
      :keywords,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :content_markdown,
      :content_html,
      :word_count,
      :seo_score,
      :meta_title,
      :meta_description,
      :faq_schema_json,
      :article_schema_json,
      :external_url,
      :published_at
    ])
    |> validate_required([:site_id, :tenant, :title, :slug, :language, :status, :source_type])
    |> unique_constraint([:site_id, :slug])
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :brief_id,
      :tenant,
      :youtube_source_id,
      :bulk_generation_job_id,
      :title,
      :slug,
      :language,
      :country,
      :locale,
      :status,
      :source_type,
      :keywords,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :content_markdown,
      :content_html,
      :word_count,
      :seo_score,
      :meta_title,
      :meta_description,
      :faq_schema_json,
      :article_schema_json,
      :external_url,
      :published_at
    ])
    |> validate_required([:tenant, :title, :slug, :language, :status, :source_type])
  end
end

defmodule AutopublishAi.Api.Models.ArticleVersion do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "article_versions" do
    field :article_id, :binary_id
    field :revision_number, :integer
    field :content_markdown, :string
    field :change_summary, :string
    field :prompt_snapshot, :map
    field :provider, :string
    field :provider_model, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :article_id,
      :revision_number,
      :content_markdown,
      :change_summary,
      :prompt_snapshot,
      :provider,
      :provider_model
    ])
    |> validate_required([:article_id, :revision_number, :prompt_snapshot])
  end
end

defmodule AutopublishAi.Api.Models.GenerationJob do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "generation_jobs" do
    field :workspace_id, :binary_id
    field :site_id, :binary_id
    field :article_id, :binary_id
    field :job_type, :string
    field :status, :string
    field :input_json, :map
    field :output_json, :map
    field :provider, :string
    field :provider_model, :string
    field :started_at, :utc_datetime_usec
    field :completed_at, :utc_datetime_usec
    field :error_code, :string
    field :error_message, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :site_id,
      :article_id,
      :job_type,
      :status,
      :input_json,
      :output_json,
      :provider,
      :provider_model,
      :started_at,
      :completed_at,
      :error_code,
      :error_message
    ])
    |> validate_required([:workspace_id, :job_type, :status, :input_json, :output_json])
  end
end

defmodule AutopublishAi.Api.Models.PublishJob do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "publish_jobs" do
    field :article_id, :binary_id
    field :tenant, :string
    field :cms_connection_id, :binary_id
    field :status, :string
    field :target_provider, :string
    field :target_status, :string
    field :scheduled_for, :utc_datetime_usec
    field :published_at, :utc_datetime_usec
    field :external_post_id, :string
    field :external_url, :string
    field :error_message, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :article_id,
      :tenant,
      :cms_connection_id,
      :status,
      :target_provider,
      :target_status,
      :scheduled_for,
      :published_at,
      :external_post_id,
      :external_url,
      :error_message
    ])
    |> validate_required([:article_id, :tenant, :status, :target_provider, :target_status])
  end
end

defmodule AutopublishAi.Api.Models.ContentSchedule do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "content_schedules" do
    field :site_id, :binary_id
    field :source_type, :string
    field :source_config_json, :map
    field :cadence, :string
    field :max_per_run, :integer
    field :target_connection_id, :binary_id
    field :target_status, :string
    field :enabled, :boolean
    field :last_run_at, :utc_datetime_usec
    field :next_run_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :site_id,
      :source_type,
      :source_config_json,
      :cadence,
      :max_per_run,
      :target_connection_id,
      :target_status,
      :enabled,
      :last_run_at,
      :next_run_at
    ])
    |> validate_required([
      :site_id,
      :source_type,
      :source_config_json,
      :cadence,
      :max_per_run,
      :target_status,
      :enabled
    ])
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :source_type,
      :source_config_json,
      :cadence,
      :max_per_run,
      :target_connection_id,
      :target_status,
      :enabled,
      :last_run_at,
      :next_run_at
    ])
  end
end
