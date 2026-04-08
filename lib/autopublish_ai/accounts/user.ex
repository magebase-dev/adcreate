defmodule AutopublishAi.Accounts.User do
  @moduledoc "Ash-backed user resource layered over the existing accounts table."

  use Ash.Resource,
    domain: AutopublishAi.Accounts,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshAuthentication, AshAdmin.Resource],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "users"
    repo AutopublishAi.Repo
    identity_index_names unique_email: "users_email_index"
  end

  attributes do
    uuid_primary_key :id

    attribute :email, :string do
      allow_nil? false
      public? true
      constraints match: ~r/^[^\s]+@[^\s]+$/
    end

    attribute :name, :string do
      allow_nil? false
      public? true
      constraints min_length: 2, max_length: 120
    end

    attribute :avatar_url, :string do
      allow_nil? true
      public? true
    end

    attribute :password_hash, :string do
      allow_nil? true
      public? false
      sensitive? true
    end

    attribute :brevo_contact_id, :string do
      allow_nil? true
      public? false
    end

    attribute :marketing_opt_in, :boolean do
      allow_nil? false
      default false
      public? true
    end

    attribute :email_verified_at, :utc_datetime_usec do
      allow_nil? true
      public? true
    end

    attribute :last_login_at, :utc_datetime_usec do
      allow_nil? true
      public? true
    end

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  authentication do
    subject_name(:oauth)

    strategies do
      google :google do
        client_id(fn _secret_name, _resource ->
          {:ok, System.fetch_env!("GOOGLE_OAUTH_CLIENT_ID")}
        end)

        client_secret(fn _secret_name, _resource ->
          {:ok, System.fetch_env!("GOOGLE_OAUTH_CLIENT_SECRET")}
        end)

        redirect_uri(fn _secret_name, _resource ->
          base_url = System.get_env("APP_PUBLIC_URL") || "http://localhost:4000"

          {:ok, "#{String.trim_trailing(base_url, "/")}/auth"}
        end)

        prevent_hijacking?(false)
      end

      password :password do
        identity_field(:email)
        hashed_password_field(:password_hash)
        register_action_accept([:name])
        require_confirmed_with(:email_verified_at)
        sign_in_tokens_enabled?(false)
      end
    end
  end

  identities do
    identity :unique_email, [:email]
  end

  actions do
    create :register_with_google do
      argument :user_info, :map, allow_nil?: false
      argument :oauth_tokens, :map, allow_nil?: false, sensitive?: true

      upsert? true
      upsert_identity :unique_email
      upsert_fields [:email, :name, :avatar_url, :email_verified_at, :last_login_at]

      change fn changeset, _context ->
        user_info = Ash.Changeset.get_argument(changeset, :user_info)
        now = DateTime.utc_now() |> DateTime.truncate(:microsecond)

        email =
          (Map.get(user_info, "email") || Map.get(user_info, :email) ||
             raise("google oauth user info is missing an email"))
          |> String.downcase()

        name =
          Map.get(user_info, "name") || Map.get(user_info, :name) ||
            Map.get(user_info, "given_name") || Map.get(user_info, :given_name) ||
            raise("google oauth user info is missing a display name")

        avatar_url =
          Map.get(user_info, "picture") || Map.get(user_info, :picture) ||
            Map.get(user_info, "avatar_url") || Map.get(user_info, :avatar_url)

        changeset
        |> Ash.Changeset.change_attribute(:email, email)
        |> Ash.Changeset.change_attribute(:name, name)
        |> Ash.Changeset.change_attribute(:avatar_url, avatar_url)
        |> Ash.Changeset.change_attribute(:email_verified_at, now)
        |> Ash.Changeset.change_attribute(:last_login_at, now)
      end
    end

    defaults [:read]
  end

  policies do
    policy always() do
      authorize_if always()
    end
  end

  admin do
  end
end
