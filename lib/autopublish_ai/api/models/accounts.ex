defmodule AutopublishAi.Api.Models.User do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "users" do
    field :email, :string
    field :name, :string
    field :avatar_url, :string
    field :password_hash, :string
    field :brevo_contact_id, :string
    field :marketing_opt_in, :boolean
    field :email_verified_at, :utc_datetime_usec
    field :last_login_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :email,
      :name,
      :avatar_url,
      :password_hash,
      :brevo_contact_id,
      :marketing_opt_in,
      :email_verified_at,
      :last_login_at
    ])
    |> validate_required([:email, :name, :password_hash])
    |> unique_constraint(:email)
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :name,
      :avatar_url,
      :password_hash,
      :brevo_contact_id,
      :marketing_opt_in,
      :email_verified_at,
      :last_login_at
    ])
    |> validate_required([:name])
  end
end

defmodule AutopublishAi.Api.Models.Workspace do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "workspaces" do
    field :name, :string
    field :slug, :string
    field :tenant, :string
    field :owner_user_id, :binary_id
    field :default_site_id, :binary_id
    field :plan_key, :string
    field :billing_interval, :string
    field :settings, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec create_changeset(t(), map()) :: Ecto.Changeset.t()
  def create_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :name,
      :slug,
      :tenant,
      :owner_user_id,
      :default_site_id,
      :plan_key,
      :billing_interval,
      :settings
    ])
    |> validate_required([:name, :slug, :tenant, :owner_user_id, :plan_key, :billing_interval])
    |> unique_constraint(:slug)
  end

  @spec update_changeset(t(), map()) :: Ecto.Changeset.t()
  def update_changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :name,
      :slug,
      :tenant,
      :default_site_id,
      :plan_key,
      :billing_interval,
      :settings
    ])
    |> validate_required([:name, :slug, :tenant])
    |> unique_constraint(:slug)
  end
end

defmodule AutopublishAi.Api.Models.WorkspaceMembership do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "workspace_memberships" do
    field :workspace_id, :binary_id
    field :user_id, :binary_id
    field :role, :string
    field :invited_by_user_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:workspace_id, :user_id, :role, :invited_by_user_id])
    |> validate_required([:workspace_id, :user_id, :role])
    |> unique_constraint([:workspace_id, :user_id])
  end
end

defmodule AutopublishAi.Api.Models.PasswordResetToken do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "password_reset_tokens" do
    field :user_id, :binary_id
    field :token_hash, :string
    field :delivery_channel, :string
    field :expires_at, :utc_datetime_usec
    field :used_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:user_id, :token_hash, :delivery_channel, :expires_at, :used_at])
    |> validate_required([:user_id, :token_hash, :delivery_channel, :expires_at])
    |> unique_constraint(:token_hash)
  end
end

defmodule AutopublishAi.Api.Models.EmailConfirmationToken do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "email_confirmation_tokens" do
    field :user_id, :binary_id
    field :token_hash, :string
    field :expires_at, :utc_datetime_usec
    field :used_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:user_id, :token_hash, :expires_at, :used_at])
    |> validate_required([:user_id, :token_hash, :expires_at])
    |> unique_constraint(:token_hash)
  end
end

defmodule AutopublishAi.Api.Models.OAuthState do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "oauth_states" do
    field :provider, :string
    field :state, :string
    field :redirect_uri, :string
    field :status, :string
    field :user_id, :binary_id
    field :workspace_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:provider, :state, :redirect_uri, :status, :user_id, :workspace_id])
    |> validate_required([:provider, :state, :status])
    |> unique_constraint([:provider, :state])
  end
end

defmodule AutopublishAi.Api.Models.EmailDelivery do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "email_deliveries" do
    field :workspace_id, :binary_id
    field :user_id, :binary_id
    field :campaign_type, :string
    field :template_key, :string
    field :provider, :string
    field :provider_message_id, :string
    field :status, :string
    field :payload_json, :map

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :user_id,
      :campaign_type,
      :template_key,
      :provider,
      :provider_message_id,
      :status,
      :payload_json
    ])
    |> validate_required([:campaign_type, :template_key, :status])
  end
end

defmodule AutopublishAi.Api.Models.TeamInvite do
  @moduledoc false

  use AutopublishAi.Api.Schema

  schema "team_invites" do
    field :workspace_id, :binary_id
    field :email, :string
    field :role, :string
    field :invited_by_user_id, :binary_id
    field :token_hash, :string
    field :expires_at, :utc_datetime_usec
    field :accepted_at, :utc_datetime_usec
    field :accepted_by_user_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :workspace_id,
      :email,
      :role,
      :invited_by_user_id,
      :token_hash,
      :expires_at,
      :accepted_at,
      :accepted_by_user_id
    ])
    |> validate_required([
      :workspace_id,
      :email,
      :role,
      :invited_by_user_id,
      :token_hash,
      :expires_at
    ])
    |> unique_constraint(:token_hash)
  end
end
