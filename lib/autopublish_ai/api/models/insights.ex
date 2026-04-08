defmodule AutopublishAi.Api.Models.VisibilityProject do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "visibility_projects" do
    field :site_id, :binary_id
    field :brand_domain, :string
    field :keywords, :map
    field :competitor_domains, :map
    field :locale, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:site_id, :brand_domain, :keywords, :competitor_domains, :locale])
    |> validate_required([:site_id, :brand_domain, :keywords, :competitor_domains, :locale])
  end
end

defmodule AutopublishAi.Api.Models.VisibilityScan do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "visibility_scans" do
    field :visibility_project_id, :binary_id
    field :status, :string
    field :started_at, :utc_datetime_usec
    field :completed_at, :utc_datetime_usec
    field :visibility_score, :float
    field :share_of_voice, :float
    field :summary_json, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :visibility_project_id,
      :status,
      :started_at,
      :completed_at,
      :visibility_score,
      :share_of_voice,
      :summary_json
    ])
    |> validate_required([
      :visibility_project_id,
      :status,
      :visibility_score,
      :share_of_voice,
      :summary_json
    ])
  end
end

defmodule AutopublishAi.Api.Models.VisibilityCitation do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "visibility_citations" do
    field :visibility_scan_id, :binary_id
    field :platform, :string
    field :query, :string
    field :rank, :integer
    field :mentioned_domain, :string
    field :cited_url, :string
    field :competitor_domain, :string
    field :sentiment, :string
    field :action_hint, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :visibility_scan_id,
      :platform,
      :query,
      :rank,
      :mentioned_domain,
      :cited_url,
      :competitor_domain,
      :sentiment,
      :action_hint
    ])
    |> validate_required([:visibility_scan_id, :platform, :query, :rank])
  end
end

defmodule AutopublishAi.Api.Models.AnalyticsProperty do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "analytics_properties" do
    field :site_id, :binary_id
    field :provider, :string
    field :property_id, :string
    field :display_name, :string
    field :connected_at, :utc_datetime_usec
    field :status, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:site_id, :provider, :property_id, :display_name, :connected_at, :status])
    |> validate_required([:site_id, :provider, :property_id, :status])
  end
end

defmodule AutopublishAi.Api.Models.AnalyticsSnapshot do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "analytics_snapshots" do
    field :analytics_property_id, :binary_id
    field :date, :date
    field :clicks, :integer
    field :impressions, :integer
    field :ctr, :float
    field :average_position, :float
    field :top_pages_json, :map
    field :top_queries_json, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :analytics_property_id,
      :date,
      :clicks,
      :impressions,
      :ctr,
      :average_position,
      :top_pages_json,
      :top_queries_json
    ])
    |> validate_required([
      :analytics_property_id,
      :date,
      :clicks,
      :impressions,
      :ctr,
      :average_position,
      :top_pages_json,
      :top_queries_json
    ])
  end
end

defmodule AutopublishAi.Api.Models.MicroToolRun do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "micro_tool_runs" do
    field :workspace_id, :binary_id
    field :tool_slug, :string
    field :input_json, :map
    field :output_json, :map
    field :created_by_user_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:workspace_id, :tool_slug, :input_json, :output_json, :created_by_user_id])
    |> validate_required([:workspace_id, :tool_slug, :input_json, :output_json])
  end
end

defmodule AutopublishAi.Api.Models.Subscription do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "subscriptions" do
    field :workspace_id, :binary_id
    field :provider, :string
    field :stripe_customer_id, :string
    field :stripe_subscription_id, :string
    field :provider_customer_id, :string
    field :provider_subscription_id, :string
    field :customer_portal_url, :string
    field :plan_key, :string
    field :billing_interval, :string
    field :status, :string
    field :extra_site_count, :integer
    field :trial_ends_at, :utc_datetime_usec
    field :renewal_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :provider,
      :stripe_customer_id,
      :stripe_subscription_id,
      :provider_customer_id,
      :provider_subscription_id,
      :customer_portal_url,
      :plan_key,
      :billing_interval,
      :status,
      :extra_site_count,
      :trial_ends_at,
      :renewal_at
    ])
    |> validate_required([:workspace_id, :provider, :plan_key, :billing_interval, :status])
    |> unique_constraint(:workspace_id)
  end
end

defmodule AutopublishAi.Api.Models.UsageLedger do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "usage_ledgers" do
    field :workspace_id, :binary_id
    field :metric, :string
    field :delta, :integer
    field :source_type, :string
    field :source_id, :string
    field :notes, :string

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:workspace_id, :metric, :delta, :source_type, :source_id, :notes])
    |> validate_required([:workspace_id, :metric, :delta])
  end
end
