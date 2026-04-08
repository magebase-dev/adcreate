defmodule AutopublishAi.Content.Resources.CustomDomain do
  @moduledoc """
  Custom domain mapping for a managed site.

  Tracks the full lifecycle of connecting a user-owned domain to an
  AutoPublish AI-hosted site:

  1. `pending`   — domain submitted, CNAME not yet confirmed
  2. `verifying` — backend DNS check in progress
  3. `active`    — CNAME resolves correctly, SSL provisioned
  4. `failed`    — DNS check failed or SSL provisioning timed out

  ## DNS providers

  - `manual`     — user adds a CNAME record themselves (any host)
  - `cloudflare` — automated via Cloudflare API (OAuth token stored encrypted)
  - `route53`    — automated via AWS Route 53 (credentials stored encrypted)
  - `godaddy`    — automated via GoDaddy API (API key/secret stored encrypted)
  - `namecheap`  — manual with provider-specific instructions shown

  ## Plan enforcement

  Custom domains are only available on paid plans (Starter and above).
  The `:add_domain` action should be called only after confirming the
  workspace's active subscription allows custom domains.  The resource
  itself does not perform billing checks — that guard lives in the
  LiveView/service layer so the error message can be user-facing.
  """

  use Ash.Resource,
    domain: AutopublishAi.Content,
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshArchival.Resource,
      AshAdmin.Resource,
      AshCloak
    ],
    authorizers: [Ash.Policy.Authorizer]

  postgres do
    table "custom_domains"
    repo AutopublishAi.Repo
  end

  multitenancy do
    strategy :attribute
    attribute :tenant
  end

  attributes do
    uuid_primary_key :id

    attribute :workspace_id, :uuid do
      allow_nil? false
      public? true
    end

    attribute :tenant, :string do
      allow_nil? false
      public? true
    end

    attribute :site_id, :uuid do
      allow_nil? false
      public? true
    end

    # The user-supplied domain, e.g. "blog.yourcompany.com"
    attribute :domain, :string do
      allow_nil? false
      public? true
    end

    # pending | verifying | active | failed
    attribute :status, :string do
      allow_nil? false
      default "pending"
      public? true
    end

    # Random token placed in a TXT record for ownership proof (optional path)
    attribute :verification_token, :string do
      allow_nil? true
      public? false
    end

    # manual | cloudflare | route53 | godaddy | namecheap
    attribute :dns_provider, :string do
      allow_nil? true
      public? true
    end

    # Cloudflare Zone ID — stored encrypted via AshCloak
    attribute :cloudflare_zone_id, :string do
      allow_nil? true
      public? false
    end

    # Provider-side DNS record ID (used for automated cleanup)
    attribute :dns_record_id, :string do
      allow_nil? true
      public? false
    end

    # pending | provisioning | active | failed
    attribute :ssl_status, :string do
      allow_nil? true
      default "pending"
      public? true
    end

    attribute :verified_at, :utc_datetime_usec do
      allow_nil? true
      public? true
    end

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  actions do
    defaults [:destroy]

    read :read do
      primary? true
    end

    read :for_site do
      argument :site_id, :uuid, allow_nil?: false
      filter expr(site_id == ^arg(:site_id))
    end

    create :add_domain do
      accept [:site_id, :workspace_id, :tenant, :domain, :dns_provider, :cloudflare_zone_id]

      change fn changeset, _ctx ->
        domain =
          changeset
          |> Ash.Changeset.get_attribute(:domain)
          |> AutopublishAi.DomainNormalization.normalize()

        token = :crypto.strong_rand_bytes(16) |> Base.url_encode64(padding: false)

        changeset
        |> Ash.Changeset.force_change_attribute(:domain, domain)
        |> Ash.Changeset.force_change_attribute(:verification_token, token)
      end
    end

    update :set_provider do
      accept [:dns_provider, :cloudflare_zone_id, :dns_record_id]
    end

    update :mark_verifying do
      accept []
      change set_attribute(:status, "verifying")
    end

    update :mark_active do
      accept []
      require_atomic? false

      change fn changeset, _ctx ->
        now = DateTime.utc_now()

        changeset
        |> Ash.Changeset.force_change_attribute(:status, "active")
        |> Ash.Changeset.force_change_attribute(:ssl_status, "active")
        |> Ash.Changeset.force_change_attribute(:verified_at, now)
      end
    end

    update :mark_failed do
      accept []
      change set_attribute(:status, "failed")
    end
  end

  identities do
    identity :unique_domain, [:domain]
    identity :unique_domain_per_site, [:site_id, :domain]
  end

  policies do
    policy action(:add_domain) do
      authorize_if {AutopublishAi.Content.Checks.CustomDomainSlotAvailable, []}
    end

    policy always() do
      authorize_if always()
    end
  end

  cloak do
    vault AutopublishAi.Vault
    attributes [:cloudflare_zone_id]
    decrypt_by_default [:cloudflare_zone_id]
  end

  admin do
  end
end
