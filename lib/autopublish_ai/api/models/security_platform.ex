defmodule AutopublishAi.Api.Models.AuthSession do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "auth_sessions" do
    field :user_id, :binary_id
    field :workspace_id, :binary_id
    field :token_hash, :string
    field :ip_address, :string
    field :user_agent, :string
    field :expires_at, :utc_datetime_usec
    field :last_seen_at, :utc_datetime_usec
    field :rotated_at, :utc_datetime_usec
    field :revoked_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :user_id,
      :workspace_id,
      :token_hash,
      :ip_address,
      :user_agent,
      :expires_at,
      :last_seen_at,
      :rotated_at,
      :revoked_at
    ])
    |> validate_required([:user_id, :workspace_id, :token_hash, :expires_at])
    |> unique_constraint(:token_hash)
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :token_hash,
      :ip_address,
      :user_agent,
      :expires_at,
      :last_seen_at,
      :rotated_at,
      :revoked_at
    ])
  end
end

defmodule AutopublishAi.Api.Models.OAuthIdentity do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "oauth_identities" do
    field :user_id, :binary_id
    field :provider, :string
    field :provider_user_id, :string
    field :access_token, :string
    field :refresh_token, :string
    field :expires_at, :utc_datetime_usec
    field :scopes, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :user_id,
      :provider,
      :provider_user_id,
      :access_token,
      :refresh_token,
      :expires_at,
      :scopes
    ])
    |> validate_required([:user_id, :provider, :provider_user_id, :scopes])
    |> unique_constraint([:provider, :provider_user_id])
    |> unique_constraint([:user_id, :provider])
  end
end

defmodule AutopublishAi.Api.Models.PlanQuota do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "plan_quotas" do
    field :plan_key, :string
    field :limits_json, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:plan_key, :limits_json])
    |> validate_required([:plan_key, :limits_json])
    |> unique_constraint(:plan_key)
  end
end
