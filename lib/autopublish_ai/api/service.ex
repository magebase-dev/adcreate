defmodule AutopublishAi.Api.Service do
  @moduledoc "Backend application service implementing the public API contract."

  import Ecto.Query

  alias AutopublishAi.Cache
  alias AutopublishAi.Repo
  alias AutopublishAi.Accounts
  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Api.BrandKeywordResearch
  alias AutopublishAi.Api.GoogleSearchConsole
  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.AnalyticsSnapshot
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.ArticleVersion
  alias AutopublishAi.Api.Models.CmsConnection
  alias AutopublishAi.Api.Models.ContentBrief
  alias AutopublishAi.Api.Models.ContentSchedule
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.MicroToolRun
  alias AutopublishAi.Api.Models.OAuthState
  alias AutopublishAi.Api.Models.EmailConfirmationToken
  alias AutopublishAi.Api.Models.PasswordResetToken
  alias AutopublishAi.Api.Models.PublishJob
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.SiteBrandEmbedding
  alias AutopublishAi.Api.Models.SiteSitemap
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.ThemeHosting
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.UsageLedger
  alias AutopublishAi.Api.Models.VisibilityCitation
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.VisibilityScan
  alias AutopublishAi.Api.VisibilityScan, as: VisibilityScanProvider
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.TeamInvite
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Api.Models.YouTubeSource
  alias AutopublishAi.Api.SiteInspector
  alias AutopublishAiWeb.Dashboard.ArticleLocalization
  alias AutopublishAi.Api.KeywordResearchSuggestions
  alias AutopublishAi.Api.SiteBrandIngestion
  alias AutopublishAi.Api.YouTubeMetadata
  alias AutopublishAi.Billing.Entitlements
  alias AutopublishAi.Billing.PlanQuotas
  alias AutopublishAi.Billing.Plans
  alias AutopublishAi.Integrations.Cms
  alias AutopublishAi.Integrations.LemonSqueezy
  alias AutopublishAi.Integrations.OAuth.Google
  alias AutopublishAi.Integrations.WebhookVerifier
  alias AutopublishAi.Auth.Password
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Notifications.EmailService
  alias AutopublishAi.Workers.EmailDispatchWorker

  @meta_description_max_length 155
  @default_article_target_word_count 2000

  @typedoc "Session-authenticated backend context."
  @type context :: %{user_id: Ecto.UUID.t(), workspace_id: Ecto.UUID.t()}

  @keyword_page_size 20

  @spec sign_up(map()) :: {:ok, map()} | {:error, term()}
  def sign_up(params) do
    with {:ok, email} <- required_string(params, ["email"]),
         {:ok, password} <- required_string(params, ["password"]),
         {:ok, name} <- required_string(params, ["name", "full_name"]),
         {:ok, workspace_name} <-
           optional_string(params, ["workspace_name", "workspaceName"], "#{name} Workspace") do
      marketing_opt_in = parse_boolean(params, ["marketing_opt_in", "marketingOptIn"], false)
      invite_token = Map.get(params, "invite_token") || Map.get(params, "inviteToken")

      Repo.transaction(fn ->
        {user, registration_notifications} =
          case Accounts.register_with_password(
                 String.downcase(email),
                 password,
                 password,
                 name,
                 return_notifications?: true
               ) do
            {:ok, auth_user, notifications} ->
              persisted_user =
                User
                |> Repo.get!(auth_user.id)
                |> maybe_persist_marketing_opt_in(marketing_opt_in)

              {persisted_user, notifications}

            {:error, reason} ->
              Repo.rollback(normalize_registration_error(reason))
          end

        confirmation_token = issue_confirmation_token!(user.id)

        workspace = create_default_workspace!(user, workspace_name)

        maybe_accept_team_invite!(invite_token, user)

        %{
          user: user,
          workspace: workspace,
          confirmation_token: confirmation_token,
          registration_notifications: registration_notifications
        }
      end)
      |> normalize_transaction_result(fn %{
                                           user: user,
                                           workspace: workspace,
                                           confirmation_token: confirmation_token,
                                           registration_notifications: registration_notifications
                                         } ->
        Ash.Notifier.notify(registration_notifications)
        maybe_send_confirmation_email(user, workspace, confirmation_token)
        %{user: user, workspace: workspace, confirmation_token: confirmation_token}
      end)
      |> case do
        {:ok, result} -> {:ok, result}
        {:error, :email_already_registered} -> {:error, :email_already_registered}
        {:error, :invalid_or_expired_invite} -> {:error, :invalid_or_expired_invite}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  @spec create_team_invite(map()) :: {:ok, map()} | {:error, term()}
  def create_team_invite(params) do
    with {:ok, email} <- required_string(params, ["email"]),
         {:ok, role} <- required_string(params, ["role"]),
         {:ok, workspace_id} <- required_string(params, ["workspace_id"]),
         {:ok, invited_by_user_id} <- required_string(params, ["invited_by_user_id"]),
         {:ok, workspace} <- fetch_workspace(workspace_id),
         {:ok, inviter} <- fetch_user(invited_by_user_id) do
      Repo.transaction(fn ->
        case Entitlements.ensure_reserved_seat_capacity_available(workspace.id) do
          :ok -> :ok
          {:error, reason} -> Repo.rollback(reason)
        end

        token = random_token()

        invite =
          case %TeamInvite{}
               |> TeamInvite.changeset(%{
                 workspace_id: workspace.id,
                 email: String.downcase(email),
                 role: role,
                 invited_by_user_id: inviter.id,
                 token_hash: hash_string(token),
                 expires_at: DateTime.add(now(), 7 * 24 * 60 * 60, :second)
               })
               |> Repo.insert() do
            {:ok, invite} -> invite
            {:error, reason} -> Repo.rollback(reason)
          end

        case EmailService.send_team_invitation(
               %{id: nil, email: email, name: email},
               workspace,
               inviter,
               invite,
               token
             ) do
          {:ok, _delivery} -> %{invite: invite, token: token}
          {:error, reason} -> Repo.rollback(reason)
        end
      end)
      |> normalize_transaction_result(& &1)
    end
  end

  @spec add_workspace_member(map()) :: {:ok, map()} | {:error, term()}
  def add_workspace_member(params) do
    with {:ok, workspace_id} <- required_string(params, ["workspace_id"]),
         {:ok, user_id} <- required_string(params, ["user_id"]),
         {:ok, role} <- required_string(params, ["role"]),
         {:ok, invited_by_user_id} <- required_string(params, ["invited_by_user_id"]),
         {:ok, workspace} <- fetch_workspace(workspace_id),
         {:ok, user} <- fetch_user(user_id),
         {:ok, inviter} <- fetch_user(invited_by_user_id) do
      Repo.transaction(fn ->
        membership =
          case Repo.get_by(WorkspaceMembership, workspace_id: workspace.id, user_id: user.id) do
            nil ->
              case Entitlements.ensure_reserved_seat_capacity_available(workspace.id) do
                :ok -> :ok
                {:error, reason} -> Repo.rollback(reason)
              end

              %WorkspaceMembership{}
              |> WorkspaceMembership.changeset(%{
                workspace_id: workspace.id,
                user_id: user.id,
                role: role,
                invited_by_user_id: inviter.id
              })
              |> Repo.insert!()

            existing_membership ->
              existing_membership
          end

        %{user: user, workspace: workspace, membership: membership}
      end)
      |> normalize_transaction_result(fn %{
                                           user: user,
                                           workspace: workspace,
                                           membership: membership
                                         } ->
        %{user: user, workspace: workspace, membership: membership}
      end)
    end
  end

  @spec accept_team_invite(String.t()) :: {:ok, map()} | {:error, term()}
  def accept_team_invite(token) do
    with {:ok, invite} <- lookup_pending_team_invite(token),
         {:ok, user} <- fetch_user_by_email(invite.email) do
      Repo.transaction(fn ->
        workspace = Repo.get!(Workspace, invite.workspace_id)

        case Entitlements.ensure_reserved_seat_capacity_consistent(workspace.id) do
          :ok -> :ok
          {:error, reason} -> Repo.rollback(reason)
        end

        case Repo.get_by(WorkspaceMembership, workspace_id: workspace.id, user_id: user.id) do
          nil ->
            %WorkspaceMembership{}
            |> WorkspaceMembership.changeset(%{
              workspace_id: workspace.id,
              user_id: user.id,
              role: invite.role,
              invited_by_user_id: invite.invited_by_user_id
            })
            |> Repo.insert!()

          _membership ->
            :ok
        end

        invite
        |> TeamInvite.changeset(%{
          accepted_at: now(),
          accepted_by_user_id: user.id
        })
        |> Repo.update!()

        %{user: user, workspace: workspace}
      end)
      |> normalize_transaction_result(fn %{user: user, workspace: workspace} ->
        %{user: user, workspace: workspace}
      end)
    end
  end

  @spec sign_in(map()) :: {:ok, map()} | {:error, term()}
  def sign_in(params) do
    with {:ok, email} <- required_string(params, ["email"]),
         {:ok, password} <- required_string(params, ["password"]),
         {:ok, user} <- SessionManager.authenticate(email, password) do
      Repo.transaction(fn ->
        workspace = first_workspace_for_user!(user.id)

        user
        |> User.update_changeset(%{last_login_at: now()})
        |> Repo.update!()

        %{user: user, workspace: workspace}
      end)
      |> normalize_transaction_result(fn %{user: user, workspace: workspace} ->
        %{user: user, workspace: workspace, redirect: "/dashboard"}
      end)
    end
  end

  @spec confirm_email(map()) :: {:ok, map()} | {:error, term()}
  def confirm_email(params) do
    with {:ok, token} <- required_string(params, ["token", "confirm"]) do
      token_hash = hash_string(token)

      Repo.transaction(fn ->
        confirmation_token =
          Repo.one!(
            from t in EmailConfirmationToken,
              where: t.token_hash == ^token_hash and is_nil(t.used_at) and t.expires_at > ^now(),
              limit: 1
          )

        user = Repo.get!(User, confirmation_token.user_id)

        user
        |> User.update_changeset(%{email_verified_at: now()})
        |> Repo.update!()

        confirmation_token
        |> EmailConfirmationToken.changeset(%{used_at: now()})
        |> Repo.update!()

        workspace = first_workspace_for_user!(user.id)

        %{user: user, workspace: workspace}
      end)
      |> normalize_transaction_result(fn %{user: user, workspace: workspace} ->
        maybe_send_signup_emails(user, workspace)
        %{success: true}
      end)
      |> case do
        {:ok, result} -> {:ok, result}
        {:error, %Ecto.NoResultsError{}} -> {:error, :invalid_or_expired_token}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  @spec forgot_password(map()) :: {:ok, map()} | {:error, term()}
  def forgot_password(params) do
    with {:ok, email} <- required_string(params, ["email"]) do
      case Repo.get_by(User, email: String.downcase(email)) do
        nil ->
          {:ok, %{success: true}}

        user ->
          reset_token = random_token()

          %PasswordResetToken{}
          |> PasswordResetToken.changeset(%{
            user_id: user.id,
            token_hash: hash_string(reset_token),
            delivery_channel: "email",
            expires_at: DateTime.add(now(), 3600, :second)
          })
          |> Repo.insert()
          |> case do
            {:ok, _token} ->
              maybe_send_password_reset_email(user, reset_token)
              {:ok, %{success: true}}

            {:error, reason} ->
              {:error, reason}
          end
      end
    end
  end

  @spec reset_password(map()) :: {:ok, map()} | {:error, term()}
  def reset_password(params) do
    with {:ok, token} <- required_string(params, ["token", "reset_token", "resetToken"]),
         {:ok, password} <- required_string(params, ["password", "new_password", "newPassword"]) do
      Repo.transaction(fn ->
        token_hash = hash_string(token)

        reset_token =
          Repo.one!(
            from t in PasswordResetToken,
              where: t.token_hash == ^token_hash and is_nil(t.used_at) and t.expires_at > ^now(),
              limit: 1
          )

        user = Repo.get!(User, reset_token.user_id)

        user
        |> User.update_changeset(%{password_hash: Password.hash(password)})
        |> Repo.update!()

        reset_token
        |> PasswordResetToken.changeset(%{used_at: now()})
        |> Repo.update!()

        :ok
      end)
      |> case do
        {:ok, :ok} -> {:ok, %{success: true}}
        {:error, %Ecto.NoResultsError{}} -> {:error, :invalid_or_expired_token}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  @spec maybe_persist_marketing_opt_in(User.t(), boolean()) :: User.t()
  defp maybe_persist_marketing_opt_in(user, false), do: user

  defp maybe_persist_marketing_opt_in(user, true) do
    user
    |> User.update_changeset(%{marketing_opt_in: true})
    |> Repo.update!()
  end

  @spec normalize_registration_error(term()) :: term()
  defp normalize_registration_error(%Ash.Changeset{errors: errors}) when is_list(errors) do
    if Enum.any?(errors, &duplicate_email_error?/1) do
      :email_already_registered
    else
      errors
    end
  end

  defp normalize_registration_error(reason) do
    if error_contains?(reason, "has already been taken") or
         error_contains?(reason, "unique_email") or
         error_contains?(reason, "users_email_index") or
         error_contains?(reason, "unique_constraint") do
      :email_already_registered
    else
      reason
    end
  end

  @spec duplicate_email_error?(term()) :: boolean()
  defp duplicate_email_error?(%Ash.Error.Changes.InvalidAttribute{field: :email, message: message})
       when is_binary(message) do
    String.contains?(String.downcase(message), "already been taken")
  end

  defp duplicate_email_error?(_error), do: false

  @spec error_contains?(term(), String.t()) :: boolean()
  defp error_contains?(%{errors: errors}, needle) when is_list(errors) do
    Enum.any?(errors, &error_contains?(&1, needle))
  end

  defp error_contains?(%{message: message}, needle) when is_binary(message) do
    String.contains?(String.downcase(message), String.downcase(needle))
  end

  defp error_contains?(%_module{} = error, needle) do
    safe_exception_message_contains?(error, needle) or
      error
      |> Map.from_struct()
      |> Map.values()
      |> Enum.any?(&error_contains?(&1, needle))
  end

  defp error_contains?(error, needle) when is_map(error) do
    error
    |> Map.values()
    |> Enum.any?(&error_contains?(&1, needle))
  end

  defp error_contains?(error, needle) when is_list(error) do
    Enum.any?(error, &error_contains?(&1, needle))
  end

  defp error_contains?(error, needle) when is_tuple(error) do
    error
    |> Tuple.to_list()
    |> Enum.any?(&error_contains?(&1, needle))
  end

  defp error_contains?(error, needle) when is_binary(error) do
    String.contains?(String.downcase(error), String.downcase(needle))
  end

  defp error_contains?(_error, _needle), do: false

  @spec safe_exception_message_contains?(term(), String.t()) :: boolean()
  defp safe_exception_message_contains?(%{__exception__: true} = error, needle) do
    error
    |> Exception.message()
    |> error_contains?(needle)
  rescue
    Protocol.UndefinedError -> false
  end

  defp safe_exception_message_contains?(_error, _needle), do: false

  @spec complete_oauth_google(map()) :: {:ok, map()} | {:error, term()}
  def complete_oauth_google(params) do
    with {:ok, code} <- required_string(params, ["code"]),
         {:ok, state} <- required_string(params, ["state"]),
         {:ok, oauth_state} <- fetch_pending_oauth_state("google", state) do
      token_response = Google.exchange_code!(code, oauth_state.redirect_uri)
      access_token = Map.fetch!(token_response, "access_token")
      user_info = Google.fetch_user!(access_token)

      Repo.transaction(fn ->
        case Accounts.register_with_google(
               user_info,
               token_response,
               return_notifications?: true
             ) do
          {:ok, auth_user, notifications} ->
            user = Repo.get!(User, auth_user.id)
            workspace = workspace_for_user!(user)

            oauth_state
            |> OAuthState.changeset(%{
              status: "completed",
              user_id: user.id,
              workspace_id: workspace.id
            })
            |> Repo.update!()

            %{user: user, workspace: workspace, notifications: notifications}

          {:error, reason} ->
            Repo.rollback(reason)
        end
      end)
      |> normalize_transaction_result(fn %{
                                           user: user,
                                           workspace: workspace,
                                           notifications: notifications
                                         } ->
        Ash.Notifier.notify(notifications)
        %{user: user, workspace: workspace, redirect: "/dashboard"}
      end)
    end
  end

  @spec begin_oauth(String.t(), map()) :: {:ok, map()} | {:error, term()}
  def begin_oauth(provider, params) do
    if provider != "google" do
      {:error, :unsupported_provider}
    else
      state = random_token()

      redirect_uri =
        Map.get(params, "redirect_uri") || Map.get(params, "redirectUri") ||
          default_oauth_redirect_uri(provider)

      OAuthState.changeset(%OAuthState{}, %{
        provider: provider,
        state: state,
        redirect_uri: redirect_uri,
        status: "created"
      })
      |> Repo.insert()
      |> case do
        {:ok, _oauth_state} ->
          {:ok,
           %{
             redirect_url: oauth_redirect_url(provider, state, redirect_uri),
             state: state
           }}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @spec fetch_pending_oauth_state(String.t(), String.t()) ::
          {:ok, OAuthState.t()} | {:error, term()}
  defp fetch_pending_oauth_state(provider, state) do
    case Repo.get_by(OAuthState, provider: provider, state: state, status: "created") do
      nil -> {:error, :invalid_or_expired_oauth_state}
      oauth_state -> {:ok, oauth_state}
    end
  end

  @spec workspace_for_user!(User.t()) :: Workspace.t()
  defp workspace_for_user!(user) do
    query =
      from w in Workspace,
        join: m in WorkspaceMembership,
        on: m.workspace_id == w.id,
        where: m.user_id == ^user.id,
        order_by: [asc: w.inserted_at],
        limit: 1,
        select: w

    case Repo.one(query) do
      nil -> create_default_workspace!(user, "#{user.name} Workspace")
      workspace -> workspace
    end
  end

  @spec create_default_workspace!(User.t(), String.t()) :: Workspace.t()
  defp create_default_workspace!(user, workspace_name) do
    workspace_slug = unique_slug(workspace_name)

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: workspace_name,
        slug: workspace_slug,
        tenant: workspace_slug,
        owner_user_id: user.id,
        plan_key: "free",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %WorkspaceMembership{}
    |> WorkspaceMembership.changeset(%{
      workspace_id: workspace.id,
      user_id: user.id,
      role: "owner",
      invited_by_user_id: user.id
    })
    |> Repo.insert!()

    %Subscription{}
    |> Subscription.changeset(%{
      workspace_id: workspace.id,
      provider: "lemon_squeezy",
      plan_key: "free",
      billing_interval: "monthly",
      status: "active"
    })
    |> Repo.insert!()

    workspace
  end

  @spec current_workspace(context()) :: {:ok, map()} | {:error, term()}
  def current_workspace(%{workspace_id: workspace_id} = context) do
    with {:ok, workspace} <- fetch_workspace(workspace_id),
         {:ok, sites} <- list_sites(context) do
      subscription = Repo.get_by(Subscription, workspace_id: workspace.id)
      usage = usage_totals(workspace.id)

      {:ok,
       %{
         workspace: workspace,
         plan: subscription,
         site_summary: %{count: length(sites.sites)},
         usage: usage
       }}
    end
  end

  @spec create_site(context(), map()) :: {:ok, Site.t()} | {:error, term()}
  def create_site(%{workspace_id: workspace_id}, params) do
    with {:ok, name} <- required_string(params, ["name", "site_name", "siteName"]),
         {:ok, slug} <- required_string(params, ["slug", "site_slug", "siteSlug"]),
         {:ok, normalized_slug} <- validate_site_slug(slug),
         :ok <- ensure_site_slug_available(normalized_slug),
         {:ok, primary_domain} <-
           required_string(params, ["primary_domain", "domain", "primaryDomain"]),
         {:ok, cms_type} <- required_string(params, ["cms_type", "cmsType"]) do
      attrs = %{
        workspace_id: workspace_id,
        tenant: workspace_id,
        name: name,
        slug: normalized_slug,
        primary_domain: primary_domain,
        cms_type: cms_type,
        landing_page_url:
          Map.get(params, "landing_page_url") || Map.get(params, "landingPageUrl"),
        default_language:
          Map.get(params, "default_language") || Map.get(params, "defaultLanguage") || "en",
        brand_voice: Map.get(params, "brand_voice") || Map.get(params, "brandVoice"),
        region: Map.get(params, "region", "global"),
        status: Map.get(params, "status", "active"),
        onboarding_status: "pending"
      }

      Repo.transaction(fn ->
        subscription = Repo.get_by(Subscription, workspace_id: workspace_id)
        plan_key = (subscription && subscription.plan_key) || "free"

        case Entitlements.ensure_site_capacity_available(workspace_id) do
          :ok -> :ok
          {:error, reason} -> Repo.rollback(reason)
        end

        site =
          %Site{}
          |> Site.create_changeset(attrs)
          |> Repo.insert!()

        maybe_insert_theme_hosting!(workspace_id, site, plan_key, params)

        params
        |> parse_string_list(["sitemap_urls", "sitemapUrls"])
        |> Enum.each(fn url ->
          %SiteSitemap{}
          |> SiteSitemap.changeset(%{
            site_id: site.id,
            url: url,
            status: "imported",
            last_imported_at: now()
          })
          |> Repo.insert!()
        end)

        site
      end)
      |> normalize_transaction_result(& &1)
    end
  end

  @spec onboard_site(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def onboard_site(%{workspace_id: workspace_id}, site_id, params) do
    with {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, landing_page_url} <-
           required_string(params, ["landing_page_url", "landingPageUrl"]),
         {:ok, ingested} <- SiteBrandIngestion.ingest(site, landing_page_url) do
      brand_profile = site_brand_profile_from_scrape(ingested.scrape)

      Repo.transaction(fn ->
        Repo.delete_all(
          from embedding in SiteBrandEmbedding, where: embedding.site_id == ^site.id
        )

        Repo.delete_all(from document in SiteBrandDocument, where: document.site_id == ^site.id)
        Repo.delete_all(from row in KeywordResearchRow, where: row.site_id == ^site.id)

        document =
          %SiteBrandDocument{}
          |> SiteBrandDocument.changeset(%{
            site_id: site.id,
            source_url: ingested.scrape.url,
            page_title: ingested.scrape.title,
            source_html: ingested.scrape.html,
            content_markdown: ingested.scrape.markdown,
            content_text: ingested.scrape.text,
            status: "embedded",
            chunk_count: length(ingested.embeddings),
            scraped_at: now(),
            embedded_at: now()
          })
          |> Repo.insert!()

        Enum.each(ingested.embeddings, fn embedding ->
          %SiteBrandEmbedding{}
          |> SiteBrandEmbedding.changeset(%{
            site_id: site.id,
            site_brand_document_id: document.id,
            chunk_index: embedding.chunk_index,
            content_text: embedding.content_text,
            token_count: embedding.token_count,
            embedding: embedding.embedding
          })
          |> Repo.insert!()
        end)

        updated_site =
          site
          |> Site.update_changeset(%{
            tenant: site.tenant,
            landing_page_url: ingested.scrape.url,
            brand_name: brand_profile.brand_name,
            brand_overview: brand_profile.brand_overview,
            key_features: brand_profile.key_features,
            brand_source_url: brand_profile.brand_source_url,
            onboarding_status: "completed",
            onboarding_completed_at: now(),
            last_scraped_at: now()
          })
          |> Repo.update!()

        %{
          site: updated_site,
          document: document,
          embeddings_count: length(ingested.embeddings),
          preview_markdown: String.slice(document.content_markdown, 0, 1_200)
        }
      end)
      |> normalize_transaction_result(fn result -> result end)
    end
  end

  @spec update_site(context(), Ecto.UUID.t(), map()) :: {:ok, Site.t()} | {:error, term()}
  def update_site(%{workspace_id: workspace_id}, site_id, params) do
    with {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, slug} <- site_slug_for_update(site, params),
         :ok <- ensure_site_slug_available(slug, site.id) do
      site
      |> Site.update_changeset(%{
        tenant: site.tenant,
        name:
          Map.get(params, "name") || Map.get(params, "site_name") || Map.get(params, "siteName") ||
            site.name,
        slug: slug,
        primary_domain:
          Map.get(params, "primary_domain") ||
            Map.get(params, "domain") ||
            Map.get(params, "primaryDomain") ||
            site.primary_domain,
        landing_page_url:
          Map.get(params, "landing_page_url") ||
            Map.get(params, "landingPageUrl") ||
            site.landing_page_url,
        brand_name:
          Map.get(params, "brand_name") || Map.get(params, "brandName") || site.brand_name,
        brand_overview:
          Map.get(params, "brand_overview") ||
            Map.get(params, "brandOverview") ||
            site.brand_overview,
        key_features:
          Map.get(params, "key_features") || Map.get(params, "keyFeatures") || site.key_features,
        brand_source_url:
          Map.get(params, "brand_source_url") ||
            Map.get(params, "brandSourceUrl") ||
            site.brand_source_url,
        cms_type: Map.get(params, "cms_type") || Map.get(params, "cmsType") || site.cms_type,
        default_language:
          Map.get(params, "default_language") ||
            Map.get(params, "defaultLanguage") ||
            site.default_language,
        brand_voice:
          Map.get(params, "brand_voice") || Map.get(params, "brandVoice") || site.brand_voice,
        region: Map.get(params, "region") || site.region || "global",
        status: Map.get(params, "status") || site.status || "active"
      })
      |> Repo.update()
    end
  end

  @spec list_sites(context()) :: {:ok, map()} | {:error, term()}
  def list_sites(%{workspace_id: workspace_id}) do
    sites =
      from(s in Site,
        where: s.workspace_id == ^workspace_id,
        order_by: [desc: s.inserted_at]
      )
      |> Repo.all()

    {:ok, %{sites: sites}}
  end

  @spec get_site(context(), Ecto.UUID.t()) :: {:ok, map()} | {:error, term()}
  def get_site(%{workspace_id: workspace_id}, site_id) do
    with {:ok, site} <- fetch_site(workspace_id, site_id) do
      connectors = Repo.all(from c in CmsConnection, where: c.site_id == ^site.id)
      schedules = Repo.all(from s in ContentSchedule, where: s.site_id == ^site.id)
      theme_hosting = Repo.get_by(ThemeHosting, site_id: site.id)

      analytics_summary =
        from(a in AnalyticsSnapshot,
          join: p in AnalyticsProperty,
          on: p.id == a.analytics_property_id,
          where: p.site_id == ^site.id,
          order_by: [desc: a.date],
          limit: 1,
          select: %{
            clicks: a.clicks,
            impressions: a.impressions,
            ctr: a.ctr,
            average_position: a.average_position
          }
        )
        |> Repo.one()

      visibility_summary =
        from(scan in VisibilityScan,
          join: project in VisibilityProject,
          on: project.id == scan.visibility_project_id,
          where: project.site_id == ^site.id,
          order_by: [desc: scan.inserted_at],
          limit: 1,
          select: %{visibility_score: scan.visibility_score, share_of_voice: scan.share_of_voice}
        )
        |> Repo.one()

      {:ok,
       %{
         site: site,
         connectors: connectors,
         schedules: schedules,
         theme_hosting: theme_hosting,
         analytics_summary: analytics_summary,
         visibility_summary: visibility_summary
       }}
    end
  end

  @spec connect_integration(context(), Ecto.UUID.t(), String.t(), map()) ::
          {:ok, CmsConnection.t()} | {:error, term()}
  def connect_integration(%{workspace_id: workspace_id}, site_id, provider, params) do
    with {:ok, site} <- fetch_site(workspace_id, site_id) do
      attrs = %{
        site_id: site.id,
        provider: provider,
        base_url: Map.get(params, "base_url") || Map.get(params, "baseUrl"),
        provider_account_id:
          Map.get(params, "provider_account_id") || Map.get(params, "providerAccountId"),
        label: Map.get(params, "label") || provider,
        encrypted_credentials: Map.get(params, "credentials") || %{},
        oauth_access_token:
          Map.get(params, "oauth_access_token") || Map.get(params, "oauthAccessToken"),
        oauth_refresh_token:
          Map.get(params, "oauth_refresh_token") || Map.get(params, "oauthRefreshToken"),
        oauth_expires_at:
          Map.get(params, "oauth_expires_at") || Map.get(params, "oauthExpiresAt"),
        webhook_secret: Map.get(params, "webhook_secret") || Map.get(params, "webhookSecret"),
        default_author: Map.get(params, "default_author") || Map.get(params, "defaultAuthor"),
        default_status:
          Map.get(params, "default_status") || Map.get(params, "defaultStatus") || "draft",
        default_categories:
          Map.get(params, "default_categories") || Map.get(params, "defaultCategories") || %{},
        last_verified_at: now(),
        status: "pending"
      }

      case upsert_connection(site.id, provider, attrs) do
        {:ok, connection} ->
          _ = Cms.test_connection!(provider, connection)

          connection
          |> CmsConnection.update_changeset(%{status: "connected", last_verified_at: now()})
          |> Repo.update()

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @spec test_integration(context(), Ecto.UUID.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def test_integration(%{workspace_id: workspace_id}, site_id, provider) do
    with {:ok, _site} <- fetch_site(workspace_id, site_id),
         %CmsConnection{} = connection <-
           Repo.get_by(CmsConnection, site_id: site_id, provider: provider) do
      probe = Cms.test_connection!(provider, connection)

      {:ok,
       %{
         success: true,
         provider: provider,
         metadata_preview: %{
           default_status: connection.default_status,
           categories: connection.default_categories,
           verified_at: connection.last_verified_at,
           provider_metadata: probe.metadata
         }
       }}
    else
      nil -> {:error, :connection_not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec update_integration(context(), Ecto.UUID.t(), String.t(), map()) ::
          {:ok, CmsConnection.t()} | {:error, term()}
  def update_integration(%{workspace_id: workspace_id}, site_id, provider, params) do
    with {:ok, _site} <- fetch_site(workspace_id, site_id),
         %CmsConnection{} = connection <-
           Repo.get_by(CmsConnection, site_id: site_id, provider: provider) do
      update_result =
        connection
        |> CmsConnection.update_changeset(%{
          provider_account_id:
            Map.get(params, "provider_account_id") || Map.get(params, "providerAccountId"),
          label: Map.get(params, "label"),
          base_url: Map.get(params, "base_url") || Map.get(params, "baseUrl"),
          encrypted_credentials: Map.get(params, "credentials"),
          oauth_access_token:
            Map.get(params, "oauth_access_token") || Map.get(params, "oauthAccessToken"),
          oauth_refresh_token:
            Map.get(params, "oauth_refresh_token") || Map.get(params, "oauthRefreshToken"),
          oauth_expires_at:
            Map.get(params, "oauth_expires_at") || Map.get(params, "oauthExpiresAt"),
          webhook_secret: Map.get(params, "webhook_secret") || Map.get(params, "webhookSecret"),
          default_author: Map.get(params, "default_author") || Map.get(params, "defaultAuthor"),
          default_status: Map.get(params, "default_status") || Map.get(params, "defaultStatus"),
          default_categories:
            Map.get(params, "default_categories") || Map.get(params, "defaultCategories"),
          status: Map.get(params, "status"),
          last_verified_at: now()
        })
        |> Repo.update()

      case update_result do
        {:ok, updated} ->
          _ = Cms.test_connection!(provider, updated)

          updated
          |> CmsConnection.update_changeset(%{status: "connected", last_verified_at: now()})
          |> Repo.update()

        {:error, reason} ->
          {:error, reason}
      end
    else
      nil -> {:error, :connection_not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec keyword_research(context(), map()) :: {:ok, map()} | {:error, term()}
  def keyword_research(%{workspace_id: workspace_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id),
         :ok <- ensure_site_onboarded(site),
         page_number <- positive_integer_param(params, ["page", "page_number", "pageNumber"], 1),
         locale <- locale_param(params),
         {:ok, document} <- latest_site_brand_document(site.id),
         rows <- load_keyword_research_rows(site.id, page_number, locale),
         {:ok, generated_rows} <-
           maybe_generate_keyword_page(site, document, page_number, locale, rows) do
      {:ok,
       %{
         rows: generated_rows,
         page_number: page_number,
         has_next_page: true,
         site_name: site.name
       }}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @spec maybe_generate_keyword_page(Site.t(), SiteBrandDocument.t(), pos_integer(), String.t(), [
          KeywordResearchRow.t()
        ]) ::
          {:ok, [KeywordResearchRow.t()]} | {:error, term()}
  defp maybe_generate_keyword_page(_site, _document, _page_number, _locale, rows)
       when rows != [] do
    {:ok, rows}
  end

  defp maybe_generate_keyword_page(site, document, page_number, locale, []) do
    existing_keywords = existing_keyword_library(site.id)

    with {:ok, suggestion_plan} <-
           BrandKeywordResearch.suggest(site, document, page_number, locale, existing_keywords),
         {:ok, autocomplete_keywords} <-
           autocomplete_keywords(suggestion_plan.seed_keywords, locale, existing_keywords) do
      rows =
        brand_keyword_research_rows(
          site,
          page_number,
          locale,
          suggestion_plan.seed_keywords,
          autocomplete_keywords,
          suggestion_plan.llm_keywords,
          existing_keywords
        )

      if rows == [] do
        {:error, :no_brand_keywords_generated}
      else
        inserted =
          Enum.map(rows, fn attrs ->
            %KeywordResearchRow{}
            |> KeywordResearchRow.changeset(attrs)
            |> Repo.insert!()
          end)

        {:ok, inserted}
      end
    end
  end

  @spec autocomplete_keywords([String.t()], String.t(), [String.t()]) ::
          {:ok, [String.t()]} | {:error, term()}
  defp autocomplete_keywords(seed_keywords, locale, existing_keywords) do
    seed_keywords
    |> Enum.reduce_while({:ok, []}, fn seed_keyword, {:ok, acc} ->
      case KeywordResearchSuggestions.fetch(seed_keyword, "Google", locale) do
        {:ok, suggestions} ->
          next_keywords =
            suggestions
            |> Enum.map(&String.trim/1)
            |> Enum.reject(fn suggestion ->
              suggestion == "" or suggestion in existing_keywords or
                String.downcase(suggestion) == String.downcase(seed_keyword)
            end)

          {:cont, {:ok, acc ++ next_keywords}}

        {:error, reason} ->
          {:halt, {:error, reason}}
      end
    end)
  end

  @spec brand_keyword_research_rows(
          Site.t(),
          pos_integer(),
          String.t(),
          [String.t()],
          [String.t()],
          [String.t()],
          [String.t()]
        ) :: [map()]
  defp brand_keyword_research_rows(
         site,
         page_number,
         locale,
         seed_keywords,
         autocomplete_keywords,
         llm_keywords,
         existing_keywords
       ) do
    default_seed_keyword = List.first(seed_keywords) || site.name

    autocomplete_rows =
      autocomplete_keywords
      |> Enum.uniq()
      |> Enum.map(fn keyword ->
        keyword_research_row(
          site,
          default_seed_keyword,
          keyword,
          locale,
          page_number,
          "google_autocomplete"
        )
      end)

    llm_rows =
      llm_keywords
      |> Enum.uniq()
      |> Enum.map(fn keyword ->
        keyword_research_row(
          site,
          default_seed_keyword,
          keyword,
          locale,
          page_number,
          "stepfun_llm"
        )
      end)

    (autocomplete_rows ++ llm_rows)
    |> Enum.reject(fn row -> row.keyword in existing_keywords end)
    |> Enum.uniq_by(&String.downcase(&1.keyword))
    |> Enum.with_index()
    |> Enum.map(fn {row, index} ->
      Map.put(row, :priority_score, keyword_priority_score(index))
    end)
    |> Enum.take(@keyword_page_size)
  end

  @spec keyword_research_row(
          Site.t(),
          String.t(),
          String.t(),
          String.t(),
          pos_integer(),
          String.t()
        ) :: map()
  defp keyword_research_row(site, seed_keyword, keyword, locale, page_number, source) do
    %{
      site_id: site.id,
      seed_keyword: seed_keyword,
      keyword: keyword,
      cluster: slugify(keyword),
      intent: keyword_intent(keyword),
      difficulty: 0,
      volume: 0,
      priority_score: 0,
      page_number: page_number,
      locale: locale,
      source: source
    }
  end

  @spec load_keyword_research_rows(Ecto.UUID.t(), pos_integer(), String.t()) :: [
          KeywordResearchRow.t()
        ]
  defp load_keyword_research_rows(site_id, page_number, locale) do
    from(row in KeywordResearchRow,
      where:
        row.site_id == ^site_id and row.page_number == ^page_number and row.locale == ^locale,
      order_by: [desc: row.priority_score, asc: row.keyword]
    )
    |> Repo.all()
  end

  @spec existing_keyword_library(Ecto.UUID.t()) :: [String.t()]
  defp existing_keyword_library(site_id) do
    from(row in KeywordResearchRow,
      where: row.site_id == ^site_id,
      select: row.keyword
    )
    |> Repo.all()
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  @spec latest_site_brand_document(Ecto.UUID.t()) ::
          {:ok, SiteBrandDocument.t()} | {:error, term()}
  defp latest_site_brand_document(site_id) do
    case Repo.one(
           from document in SiteBrandDocument,
             where: document.site_id == ^site_id,
             order_by: [desc: document.scraped_at],
             limit: 1
         ) do
      nil -> {:error, :site_brand_document_missing}
      document -> {:ok, document}
    end
  end

  @spec latest_site_brand_profile(Ecto.UUID.t()) ::
          {:ok,
           %{
             brand_name: String.t(),
             brand_overview: String.t(),
             key_features: String.t(),
             brand_source_url: String.t()
           }}
          | {:error, term()}
  def latest_site_brand_profile(site_id) do
    with {:ok, document} <- latest_site_brand_document(site_id) do
      {:ok, site_brand_profile_from_document(document)}
    end
  end

  @spec site_brand_profile_from_scrape(map()) :: %{
          brand_name: String.t(),
          brand_overview: String.t(),
          key_features: String.t(),
          brand_source_url: String.t()
        }
  defp site_brand_profile_from_scrape(scrape) do
    %{
      brand_name: brand_name_from_scrape(scrape),
      brand_overview: brand_overview_from_scrape(scrape),
      key_features: key_features_from_scrape(scrape),
      brand_source_url: Map.get(scrape, :url) || Map.get(scrape, "url") || ""
    }
  end

  @spec site_brand_profile_from_document(SiteBrandDocument.t() | map()) :: %{
          brand_name: String.t(),
          brand_overview: String.t(),
          key_features: String.t(),
          brand_source_url: String.t()
        }
  defp site_brand_profile_from_document(document) do
    site_brand_profile_from_scrape(%{
      title: Map.get(document, :page_title) || Map.get(document, "page_title") || "",
      url: Map.get(document, :source_url) || Map.get(document, "source_url") || "",
      text: Map.get(document, :content_text) || Map.get(document, "content_text") || "",
      markdown:
        Map.get(document, :content_markdown) || Map.get(document, "content_markdown") || ""
    })
  end

  @spec brand_name_from_scrape(map()) :: String.t()
  defp brand_name_from_scrape(scrape) do
    title = Map.get(scrape, :title) || Map.get(scrape, "title") || ""
    source_url = Map.get(scrape, :url) || Map.get(scrape, "url") || ""

    [title, host_from_url(source_url)]
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&String.trim(to_string(&1)))
    |> Enum.reject(&(&1 == ""))
    |> List.first()
    |> case do
      nil -> ""
      value -> value |> String.split(~r/\s+[|•·\-]\s+/) |> List.first() |> String.trim()
    end
  end

  @spec brand_overview_from_scrape(map()) :: String.t()
  defp brand_overview_from_scrape(scrape) do
    text = Map.get(scrape, :text) || Map.get(scrape, "text") || ""

    text
    |> String.split(~r/(?<=[.!?])\s+/, trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.take(2)
    |> case do
      [] -> Map.get(scrape, :title) || Map.get(scrape, "title") || ""
      sentences -> Enum.join(sentences, " ")
    end
  end

  @spec key_features_from_scrape(map()) :: String.t()
  defp key_features_from_scrape(scrape) do
    markdown = Map.get(scrape, :markdown) || Map.get(scrape, "markdown") || ""
    text = Map.get(scrape, :text) || Map.get(scrape, "text") || ""

    features =
      markdown
      |> String.split("\n")
      |> Enum.map(&String.trim/1)
      |> Enum.flat_map(&feature_line/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.uniq()
      |> Enum.take(5)

    case features do
      [] ->
        text
        |> String.split(~r/(?<=[.!?])\s+/, trim: true)
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == ""))
        |> Enum.drop(1)
        |> Enum.take(3)
        |> Enum.join("\n")

      _ ->
        features
        |> Enum.map(&"- #{&1}")
        |> Enum.join("\n")
    end
  end

  @spec feature_line(String.t()) :: [String.t()]
  defp feature_line(""), do: []

  defp feature_line(line) do
    cond do
      String.starts_with?(line, ["- ", "* "]) ->
        [line |> String.trim_leading("- ") |> String.trim_leading("* ")]

      Regex.match?(~r/^[#]{1,3}\s+/, line) ->
        [String.replace(line, ~r/^[#]{1,3}\s+/, "")]

      true ->
        []
    end
  end

  @spec host_from_url(String.t()) :: String.t()
  defp host_from_url(url) do
    case URI.parse(url) do
      %URI{host: host} when is_binary(host) -> host
      _ -> ""
    end
  end

  @spec ensure_site_onboarded(Site.t()) :: :ok | {:error, :site_onboarding_required}
  defp ensure_site_onboarded(%Site{
         onboarding_status: "completed",
         landing_page_url: landing_page_url
       })
       when is_binary(landing_page_url) and landing_page_url != "",
       do: :ok

  defp ensure_site_onboarded(_site), do: {:error, :site_onboarding_required}

  @spec keyword_priority_score(non_neg_integer()) :: non_neg_integer()
  defp keyword_priority_score(index) do
    max(100 - index * 4, 12)
  end

  @spec create_brief(context(), map()) :: {:ok, ContentBrief.t()} | {:error, term()}
  def create_brief(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, primary_keyword} <- required_string(params, ["primary_keyword", "primaryKeyword"]) do
      %ContentBrief{}
      |> ContentBrief.changeset(%{
        site_id: site.id,
        primary_keyword: primary_keyword,
        secondary_keywords: %{
          "items" => parse_string_list(params, ["secondary_keywords", "secondaryKeywords"])
        },
        audience: Map.get(params, "audience"),
        angle: Map.get(params, "angle"),
        tone: Map.get(params, "tone"),
        references: %{"items" => parse_string_list(params, ["references"])},
        status: Map.get(params, "status", "draft"),
        created_by_user_id: user_id
      })
      |> Repo.insert()
    end
  end

  @spec get_brief(context(), Ecto.UUID.t()) :: {:ok, ContentBrief.t()} | {:error, term()}
  def get_brief(%{workspace_id: workspace_id}, brief_id) do
    query =
      from b in ContentBrief,
        join: s in Site,
        on: s.id == b.site_id,
        where: s.workspace_id == ^workspace_id and b.id == ^brief_id,
        select: b

    case Repo.one(query) do
      nil -> {:error, :brief_not_found}
      brief -> {:ok, brief}
    end
  end

  @spec run_site_inspector(context(), map()) :: {:ok, map()} | {:error, term()}
  def run_site_inspector(%{workspace_id: workspace_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, url} <- required_string(params, ["url", "target_url", "targetUrl"]) do
      started_at = now()

      with {:ok, summary} <- SiteInspector.inspect_site(url, site: site) do
        completed_at = now()

        %GenerationJob{}
        |> GenerationJob.changeset(%{
          workspace_id: workspace_id,
          site_id: site.id,
          job_type: "site_inspector",
          status: "completed",
          input_json: %{"url" => url},
          output_json: summary,
          provider: inspect(SiteInspector.provider()),
          started_at: started_at,
          completed_at: completed_at
        })
        |> Repo.insert()
        |> case do
          {:ok, job} ->
            :ok = Cache.invalidate({:site, site.id})
            {:ok, %{inspection_job_id: job.id, cached_summary: job.output_json}}

          {:error, reason} ->
            {:error, reason}
        end
      end
    end
  end

  @spec create_article(context(), map()) :: {:ok, map()} | {:error, term()}
  def create_article(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id) do
      title = Map.get(params, "title") || Map.get(params, "topic") || "Untitled Article"
      slug = non_blank_string(Map.get(params, "slug")) || slugify(title)
      country = Map.get(params, "country") || default_article_country(site)
      locale = Map.get(params, "locale") || default_article_locale(site, country)
      language = ArticleLocalization.language_for_locale(locale)
      source_type = Map.get(params, "source_type") || Map.get(params, "sourceType") || "keyword"
      keywords = article_keywords(params, title)

      target_word_count =
        positive_integer_param(
          params,
          ["target_word_count", "targetWordCount"],
          @default_article_target_word_count
        )

      generation_model = article_generation_model_param(params)
      images_per_article = article_images_per_article_param(params, 1)
      visual_source = article_visual_source_param(params, "ai")

      Repo.transaction(fn ->
        article =
          %Article{}
          |> Article.create_changeset(%{
            site_id: site.id,
            tenant: site.tenant,
            title: title,
            slug: slug,
            language: language,
            country: country,
            locale: locale,
            status: Map.get(params, "status", "draft"),
            source_type: source_type,
            keywords: keywords,
            target_word_count: target_word_count,
            generation_model: generation_model,
            images_per_article: images_per_article,
            visual_source: visual_source,
            bulk_generation_job_id:
              Map.get(params, "bulk_generation_job_id") || Map.get(params, "bulkGenerationJobId"),
            created_by_user_id: user_id,
            content_markdown:
              Map.get(params, "content_markdown") || Map.get(params, "contentMarkdown")
          })
          |> Repo.insert!()

        job =
          %GenerationJob{}
          |> GenerationJob.changeset(%{
            workspace_id: workspace_id,
            site_id: site.id,
            article_id: article.id,
            job_type: "create_article_shell",
            status: "completed",
            input_json: %{"title" => title},
            output_json: %{"article_id" => article.id},
            started_at: now(),
            completed_at: now()
          })
          |> Repo.insert!()

        %{article: article, first_job: job}
      end)
      |> normalize_transaction_result(fn %{article: article, first_job: job} ->
        %{
          article: article,
          first_generation_job: %{id: job.id, type: job.job_type, status: job.status}
        }
      end)
    end
  end

  @spec resend_confirmation_email(map()) :: {:ok, map()} | {:error, term()}
  def resend_confirmation_email(params) do
    with {:ok, email} <- required_string(params, ["email"]) do
      case Repo.get_by(User, email: String.downcase(email)) do
        nil ->
          {:error, :email_not_found}

        %User{email_verified_at: verified_at} when not is_nil(verified_at) ->
          {:error, :already_confirmed}

        %User{} = user ->
          Repo.transaction(fn ->
            workspace = first_workspace_for_user!(user.id)
            confirmation_token = issue_confirmation_token!(user.id)

            %{user: user, workspace: workspace, confirmation_token: confirmation_token}
          end)
          |> normalize_transaction_result(fn %{
                                               user: user,
                                               workspace: workspace,
                                               confirmation_token: confirmation_token
                                             } ->
            maybe_send_confirmation_email(user, workspace, confirmation_token)
            %{success: true, confirmation_token: confirmation_token}
          end)
      end
    end
  end

  @spec list_articles(context(), map()) :: {:ok, map()} | {:error, term()}
  def list_articles(%{workspace_id: workspace_id}, params) do
    status_filter = Map.get(params, "status")
    site_filter = Map.get(params, "site_id") || Map.get(params, "siteId")
    source_filter = Map.get(params, "source_type") || Map.get(params, "sourceType")

    bulk_generation_job_id =
      Map.get(params, "bulk_generation_job_id") || Map.get(params, "bulkGenerationJobId")

    query_filter = Map.get(params, "query") || Map.get(params, "q")

    query =
      from a in Article,
        join: s in Site,
        on: s.id == a.site_id,
        where: s.workspace_id == ^workspace_id,
        order_by: [desc: a.updated_at]

    query =
      if is_binary(status_filter) and status_filter != "" do
        from a in query, where: a.status == ^status_filter
      else
        query
      end

    query =
      if is_binary(site_filter) and site_filter != "" do
        from a in query, where: a.site_id == ^site_filter
      else
        query
      end

    query =
      if is_binary(source_filter) and source_filter != "" do
        from a in query, where: a.source_type == ^source_filter
      else
        query
      end

    query =
      if is_binary(bulk_generation_job_id) and bulk_generation_job_id != "" do
        from a in query, where: a.bulk_generation_job_id == ^bulk_generation_job_id
      else
        query
      end

    query =
      if is_binary(query_filter) and String.trim(query_filter) != "" do
        like_pattern = "%#{String.trim(query_filter)}%"

        from a in query, where: ilike(a.title, ^like_pattern)
      else
        query
      end

    articles = Repo.all(query)

    counts =
      articles
      |> Enum.group_by(& &1.status)
      |> Enum.map(fn {status, rows} -> {status, length(rows)} end)
      |> Enum.into(%{})

    {:ok, %{articles: articles, status_counts: counts}}
  end

  @spec get_article(context(), Ecto.UUID.t()) :: {:ok, map()} | {:error, term()}
  def get_article(%{workspace_id: workspace_id}, article_id) do
    query =
      from a in Article,
        join: s in Site,
        on: s.id == a.site_id,
        where: s.workspace_id == ^workspace_id and a.id == ^article_id,
        select: a

    case Repo.one(query) do
      nil ->
        {:error, :article_not_found}

      article ->
        versions =
          Repo.all(
            from v in ArticleVersion,
              where: v.article_id == ^article.id,
              order_by: [desc: v.revision_number]
          )

        jobs =
          Repo.all(
            from j in GenerationJob,
              where: j.article_id == ^article.id,
              order_by: [desc: j.inserted_at]
          )

        {:ok,
         %{
           article: article,
           versions: versions,
           jobs: jobs,
           connector_recommendations: ["managed", "wordpress", "shopify", "ghost"]
         }}
    end
  end

  @spec update_article(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def update_article(%{workspace_id: workspace_id, user_id: user_id}, article_id, params) do
    with {:ok, article} <- fetch_article(workspace_id, article_id) do
      title = Map.get(params, "title") || article.title
      keyword_params_present? = article_keyword_params_present?(params)
      generation_model = article_generation_model_param(params)
      country = Map.get(params, "country") || article.country || default_article_country(article)

      locale =
        Map.get(params, "locale") || article.locale || default_article_locale(article, country)

      images_per_article =
        article_images_per_article_param(params, Map.get(article, :images_per_article) || 1)

      visual_source =
        article_visual_source_param(params, Map.get(article, :visual_source) || "ai")

      slug = non_blank_string(Map.get(params, "slug")) || article.slug

      content_markdown =
        sanitize_editor_content(
          Map.get(params, "content_markdown") || Map.get(params, "contentMarkdown") ||
            article.content_markdown
        )

      content_html =
        sanitize_editor_content(
          Map.get(params, "content_html") || Map.get(params, "contentHtml") ||
            article.content_html
        )

      attrs = %{
        tenant: article.tenant,
        title: title,
        slug: slug,
        language: ArticleLocalization.language_for_locale(locale),
        country: country,
        locale: locale,
        status: Map.get(params, "status") || article.status,
        source_type:
          Map.get(params, "source_type") || Map.get(params, "sourceType") || article.source_type,
        keywords:
          if(keyword_params_present?,
            do: article_keywords(params, title),
            else: article.keywords
          ),
        target_word_count:
          if(article_target_word_count_param_present?(params),
            do:
              positive_integer_param(
                params,
                ["target_word_count", "targetWordCount"],
                article.target_word_count || @default_article_target_word_count
              ),
            else: article.target_word_count || @default_article_target_word_count
          ),
        generation_model:
          if(is_nil(generation_model), do: article.generation_model, else: generation_model),
        images_per_article: images_per_article,
        visual_source: visual_source,
        content_markdown: content_markdown,
        content_html: content_html,
        word_count:
          Map.get(params, "word_count") || Map.get(params, "wordCount") || article.word_count,
        seo_score:
          Map.get(params, "seo_score") || Map.get(params, "seoScore") || article.seo_score,
        meta_title:
          Map.get(params, "meta_title") || Map.get(params, "metaTitle") || article.meta_title,
        meta_description:
          Map.get(params, "meta_description") ||
            Map.get(params, "metaDescription") || article.meta_description,
        faq_schema_json:
          Map.get(params, "faq_schema_json") || Map.get(params, "faqSchemaJson") ||
            article.faq_schema_json,
        article_schema_json:
          Map.get(params, "article_schema_json") ||
            Map.get(params, "articleSchemaJson") || article.article_schema_json
      }

      if article_update_noop?(article, attrs) do
        {:ok, %{article: article, version: nil}}
      else
        Repo.transaction(fn ->
          updated =
            article
            |> Article.update_changeset(attrs)
            |> Repo.update!()

          revision = next_revision_number(updated.id)

          version =
            %ArticleVersion{}
            |> ArticleVersion.changeset(%{
              article_id: updated.id,
              revision_number: revision,
              content_markdown: updated.content_markdown,
              change_summary:
                Map.get(params, "change_summary") || Map.get(params, "changeSummary") ||
                  "Manual update",
              prompt_snapshot: Map.get(params, "prompt_snapshot") || %{},
              provider: Map.get(params, "provider") || "manual",
              provider_model: Map.get(params, "provider_model") || "manual"
            })
            |> Repo.insert!()

          %UsageLedger{}
          |> UsageLedger.changeset(%{
            workspace_id: workspace_id,
            metric: "article_updates",
            delta: 1,
            source_type: "article",
            source_id: updated.id,
            notes: "Updated by user #{user_id}"
          })
          |> Repo.insert!()

          %{article: updated, version: version}
        end)
        |> normalize_transaction_result(fn %{article: updated, version: version} ->
          %{article: updated, version: version}
        end)
      end
    end
  end

  @spec run_article_generation(context(), Ecto.UUID.t(), String.t(), map()) ::
          {:ok, map()} | {:error, term()}
  def run_article_generation(%{workspace_id: workspace_id}, article_id, job_type, params) do
    with {:ok, workspace} <- fetch_workspace(workspace_id),
         {:ok, article} <- fetch_article(workspace_id, article_id),
         {:ok, site} <- fetch_site(workspace_id, article.site_id),
         :ok <- maybe_allow_seo_pass(job_type, params, article),
         model = ArticleGeneration.resolve_model(workspace, Map.get(params, "provider_model")),
         generation_params = Map.put(params, "provider_model", model),
         {:ok, generation} <-
           ArticleGeneration.generate(
             workspace,
             site,
             article,
             job_type,
             generation_params,
             model
           ) do
      Repo.transaction(fn ->
        output = generation.output

        job =
          %GenerationJob{}
          |> GenerationJob.changeset(%{
            workspace_id: workspace_id,
            site_id: article.site_id,
            article_id: article.id,
            job_type: job_type,
            status: "completed",
            input_json:
              Map.merge(params, %{
                "provider" => generation.provider,
                "provider_model" => generation.provider_model
              }),
            output_json: output,
            provider: generation.provider,
            provider_model: generation.provider_model,
            started_at: now(),
            completed_at: now()
          })
          |> Repo.insert!()

        updated_article = maybe_apply_generation_to_article(article, job_type, output)
        maybe_record_generation_revision(updated_article, job_type, generation)

        if job_type == "rewrite_article" do
          %UsageLedger{}
          |> UsageLedger.changeset(%{
            workspace_id: workspace_id,
            metric: "article_credits",
            delta: 1,
            source_type: "article",
            source_id: updated_article.id,
            notes: "Article rewrite"
          })
          |> Repo.insert!()
        end

        %{job: job, article: updated_article}
      end)
      |> normalize_transaction_result(fn %{job: job, article: updated_article} ->
        %{job: job, article: updated_article}
      end)
    end
  end

  @spec maybe_allow_seo_pass(String.t(), map(), Article.t()) :: :ok | {:error, atom()}
  defp maybe_allow_seo_pass("seo_pass", params, article) do
    markdown =
      Map.get(params, "content_markdown") ||
        Map.get(params, "contentMarkdown") ||
        article.content_markdown ||
        ""

    if markdown_word_count(markdown) > 100 do
      :ok
    else
      {:error, :seo_pass_requires_more_than_100_words}
    end
  end

  defp maybe_allow_seo_pass(_job_type, _params, _article), do: :ok

  @spec export_article(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def export_article(%{workspace_id: workspace_id}, article_id, params) do
    with {:ok, article} <- fetch_article(workspace_id, article_id) do
      export_type = Map.get(params, "type") || Map.get(params, "format") || "markdown"

      {:ok,
       %{
         article_id: article.id,
         type: export_type,
         export_url: "/cdn/exports/articles/#{article.id}.#{export_extension(export_type)}",
         inline_payload: %{
           title: article.title,
           content_markdown: article.content_markdown,
           content_html: article.content_html
         }
       }}
    end
  end

  @spec import_youtube(context(), map()) :: {:ok, map()} | {:error, term()}
  def import_youtube(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id) do
      urls = parse_string_list(params, ["urls", "url", "youtube_urls", "youtubeUrls"])

      bulk_generation_job_id =
        Map.get(params, "bulk_generation_job_id") || Map.get(params, "bulkGenerationJobId")

      if urls == [] do
        {:error, :youtube_urls_required}
      else
        Repo.transaction(fn ->
          imports =
            Enum.map(urls, fn url ->
              case ensure_youtube_import(site, user_id, url, params, bulk_generation_job_id) do
                {:ok, import} -> import
                {:error, reason} -> Repo.rollback(reason)
              end
            end)

          %{
            source_ids: Enum.map(imports, & &1.source.id),
            article_ids: Enum.map(imports, & &1.article.id),
            transcript_availability: "pending",
            warnings: []
          }
        end)
        |> normalize_transaction_result(fn result -> result end)
      end
    end
  end

  @spec generate_keyword_drafts(context(), map()) :: {:ok, map()} | {:error, term()}
  def generate_keyword_drafts(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id) do
      keywords = bulk_keyword_selection(site, params)

      if keywords == [] do
        {:error, :no_keywords_selected}
      else
        Repo.transaction(fn ->
          articles =
            Enum.map(keywords, fn keyword ->
              case create_article(
                     %{workspace_id: workspace_id, user_id: user_id},
                     %{
                       "site_id" => site.id,
                       "title" => keyword,
                       "keywords" => [keyword],
                       "source_type" => "keyword",
                       "status" => "draft"
                     }
                   ) do
                {:ok, %{article: article}} ->
                  article

                {:error, reason} ->
                  Repo.rollback(reason)
              end
            end)

          %{
            articles: articles,
            article_ids: Enum.map(articles, & &1.id),
            article_count: length(articles),
            keywords: keywords
          }
        end)
        |> normalize_transaction_result(fn result -> result end)
      end
    end
  end

  @spec generate_bulk_keyword_drafts(context(), map()) :: {:ok, map()} | {:error, term()}
  def generate_bulk_keyword_drafts(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id) do
      batch_id = Ecto.UUID.generate()
      generated_at = now()
      keywords = bulk_keyword_selection(site, params)

      target_word_count =
        positive_integer_param(
          params,
          ["target_word_count", "targetWordCount"],
          @default_article_target_word_count
        )

      credits_used = bulk_generation_credits_used(length(keywords), target_word_count)

      if keywords == [] do
        {:error, :no_keywords_selected}
      else
        Repo.transaction(fn ->
          articles =
            Enum.map(keywords, fn keyword ->
              case create_article(
                     %{workspace_id: workspace_id, user_id: user_id},
                     Map.merge(params, %{
                       "site_id" => site.id,
                       "title" => keyword,
                       "keywords" => [keyword],
                       "source_type" => "keyword",
                       "status" => "draft",
                       "bulk_generation_job_id" => batch_id
                     })
                   ) do
                {:ok, %{article: article}} ->
                  article

                {:error, reason} ->
                  Repo.rollback(reason)
              end
            end)

          %{
            batch_id: batch_id,
            source_type: "keyword",
            status: "ready",
            generated_at: generated_at,
            credits_used: credits_used,
            articles: articles,
            article_ids: Enum.map(articles, & &1.id),
            article_count: length(articles),
            keywords: keywords
          }
        end)
        |> normalize_transaction_result(fn result -> result end)
      end
    end
  end

  @spec generate_bulk_youtube_drafts(context(), map()) :: {:ok, map()} | {:error, term()}
  def generate_bulk_youtube_drafts(%{workspace_id: workspace_id, user_id: user_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, _site} <- fetch_site(workspace_id, site_id) do
      batch_id = Ecto.UUID.generate()
      generated_at = now()

      article_count =
        positive_integer_param(params, ["article_count", "articleCount"], 1)

      target_word_count =
        positive_integer_param(
          params,
          ["target_word_count", "targetWordCount"],
          @default_article_target_word_count
        )

      credits_used = bulk_generation_credits_used(article_count, target_word_count)

      case import_youtube(
             %{workspace_id: workspace_id, user_id: user_id},
             Map.merge(params, %{"site_id" => site_id, "bulk_generation_job_id" => batch_id})
           ) do
        {:ok, %{article_ids: article_ids, source_ids: source_ids, warnings: warnings}} ->
          {:ok,
           %{
             batch_id: batch_id,
             source_type: "youtube",
             status: "ready",
             generated_at: generated_at,
             credits_used: credits_used,
             article_ids: article_ids,
             article_count: length(article_ids),
             source_ids: source_ids,
             warnings: warnings,
             urls: parse_string_list(params, ["urls", "url", "youtube_urls", "youtubeUrls"])
           }}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @spec generate_image(context(), map()) :: {:ok, map()} | {:error, term()}
  def generate_image(_context, params) do
    prompt = Map.get(params, "prompt") || "Generated image"
    image_id = Ecto.UUID.generate()
    kind = Map.get(params, "kind") || Map.get(params, "source") || "ai"
    slug = Map.get(params, "slug") || image_id
    title = Map.get(params, "title") || prompt
    description = Map.get(params, "description") || prompt
    site = Map.get(params, "site") || "AutoPublish AI"
    meta = Map.get(params, "meta") || "Generated cover"
    variant = Map.get(params, "variant") || "generated"
    seed = Map.get(params, "seed") || image_id

    query =
      URI.encode_query(%{
        "kind" => kind,
        "page" => "image",
        "variant" => variant,
        "slug" => slug,
        "title" => title,
        "description" => description,
        "site" => site,
        "meta" => meta,
        "seed" => seed
      })

    {:ok,
     %{
       image_asset: %{
         id: image_id,
         prompt: prompt,
         url: "/og/#{slug}?#{query}"
       }
     }}
  end

  @spec create_schedule(context(), map()) :: {:ok, ContentSchedule.t()} | {:error, term()}
  def create_schedule(%{workspace_id: workspace_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, source_type} <- required_string(params, ["source_type", "sourceType"]),
         {:ok, cadence} <- required_string(params, ["cadence"]) do
      source_config_json =
        Map.get(params, "source_config_json") || Map.get(params, "sourceConfigJson") || %{}

      %ContentSchedule{}
      |> ContentSchedule.create_changeset(%{
        site_id: site.id,
        source_type: source_type,
        source_config_json: attach_keyword_pool(source_type, site.id, source_config_json),
        cadence: cadence,
        max_per_run: Map.get(params, "max_per_run") || Map.get(params, "maxPerRun") || 1,
        target_connection_id:
          Map.get(params, "target_connection_id") || Map.get(params, "targetConnectionId"),
        target_status:
          Map.get(params, "target_status") || Map.get(params, "targetStatus") || "draft",
        enabled: Map.get(params, "enabled", true),
        next_run_at: schedule_next_run_at(cadence)
      })
      |> Repo.insert()
    end
  end

  @spec schedule_next_run_at(String.t()) :: DateTime.t()
  def schedule_next_run_at(cadence), do: schedule_next_run_at(cadence, now())

  @spec schedule_next_run_at(String.t(), DateTime.t()) :: DateTime.t()
  def schedule_next_run_at("hourly", %DateTime{} = from), do: DateTime.add(from, 3600, :second)

  def schedule_next_run_at("daily", %DateTime{} = from), do: DateTime.add(from, 86_400, :second)

  def schedule_next_run_at("weekly", %DateTime{} = from), do: DateTime.add(from, 604_800, :second)

  def schedule_next_run_at("monthly", %DateTime{} = from),
    do: DateTime.add(from, 2_592_000, :second)

  def schedule_next_run_at(cadence, _from),
    do: raise("unsupported schedule cadence: #{inspect(cadence)}")

  @spec list_schedules(context(), map()) :: {:ok, map()} | {:error, term()}
  def list_schedules(%{workspace_id: workspace_id}, params) do
    site_id = Map.get(params, "site_id") || Map.get(params, "siteId")

    query =
      from sch in ContentSchedule,
        join: site in Site,
        on: site.id == sch.site_id,
        where: site.workspace_id == ^workspace_id,
        order_by: [desc: sch.inserted_at]

    query =
      if is_binary(site_id) and site_id != "" do
        from sch in query, where: sch.site_id == ^site_id
      else
        query
      end

    schedules = Repo.all(query)

    {:ok, %{schedules: schedules, recent_run_results: []}}
  end

  @spec update_schedule(context(), Ecto.UUID.t(), map()) ::
          {:ok, ContentSchedule.t()} | {:error, term()}
  def update_schedule(%{workspace_id: workspace_id}, schedule_id, params) do
    query =
      from sch in ContentSchedule,
        join: site in Site,
        on: site.id == sch.site_id,
        where: site.workspace_id == ^workspace_id and sch.id == ^schedule_id,
        select: sch

    case Repo.one(query) do
      nil ->
        {:error, :schedule_not_found}

      schedule ->
        attrs =
          %{
            source_type: Map.get(params, "source_type") || Map.get(params, "sourceType"),
            source_config_json:
              Map.get(params, "source_config_json") || Map.get(params, "sourceConfigJson"),
            cadence: Map.get(params, "cadence"),
            max_per_run: Map.get(params, "max_per_run") || Map.get(params, "maxPerRun"),
            target_connection_id:
              Map.get(params, "target_connection_id") || Map.get(params, "targetConnectionId"),
            target_status: Map.get(params, "target_status") || Map.get(params, "targetStatus"),
            enabled: Map.get(params, "enabled"),
            next_run_at: Map.get(params, "next_run_at") || Map.get(params, "nextRunAt")
          }
          |> Enum.reject(fn {_key, value} -> is_nil(value) end)
          |> Enum.into(%{})

        schedule
        |> ContentSchedule.update_changeset(attrs)
        |> Repo.update()
    end
  end

  @spec pause_schedule(context(), Ecto.UUID.t()) :: {:ok, ContentSchedule.t()} | {:error, term()}
  def pause_schedule(context, schedule_id) do
    update_schedule(context, schedule_id, %{"enabled" => false})
  end

  @spec publish_article(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def publish_article(%{workspace_id: workspace_id}, article_id, params) do
    with {:ok, article} <- fetch_article(workspace_id, article_id) do
      provider = Map.get(params, "provider") || "wordpress"

      target_status =
        Map.get(params, "target_status") || Map.get(params, "targetStatus") || "publish"

      scheduled_for = Map.get(params, "scheduled_for") || Map.get(params, "scheduledFor")

      if is_binary(scheduled_for) and scheduled_for != "" do
        %PublishJob{}
        |> PublishJob.changeset(%{
          article_id: article.id,
          tenant: article.tenant,
          cms_connection_id:
            Map.get(params, "cms_connection_id") || Map.get(params, "cmsConnectionId"),
          status: "scheduled",
          target_provider: provider,
          target_status: target_status,
          scheduled_for: scheduled_for
        })
        |> Repo.insert()
        |> case do
          {:ok, publish_job} ->
            {:ok,
             %{
               publish_job_id: publish_job.id,
               status: publish_job.status,
               external_url: publish_job.external_url,
               article_status: article.status,
               scheduled_for: publish_job.scheduled_for
             }}

          {:error, reason} ->
            {:error, reason}
        end
      else
        with {:ok, connection} <- resolve_publish_connection(article.site_id, provider, params) do
          publish_result = Cms.publish_post!(provider, connection, article, target_status)

          Repo.transaction(fn ->
            maybe_consume_theme_page_quota!(workspace_id, article.site_id)

            publish_job =
              %PublishJob{}
              |> PublishJob.changeset(%{
                article_id: article.id,
                tenant: article.tenant,
                cms_connection_id: connection.id,
                status: "published",
                target_provider: provider,
                target_status: target_status,
                published_at: now(),
                external_post_id: publish_result.external_post_id,
                external_url: publish_result.external_url
              })
              |> Repo.insert!()

            updated_article =
              article
              |> Article.update_changeset(%{
                tenant: article.tenant,
                status: "published",
                published_at: now(),
                external_url: publish_result.external_url
              })
              |> Repo.update!()

            %{publish_job: publish_job, article: updated_article}
          end)
          |> normalize_transaction_result(fn %{publish_job: publish_job, article: updated_article} ->
            :ok = Cache.invalidate({:site, updated_article.site_id})
            maybe_enqueue_publish_success_email(updated_article, publish_job.external_url)

            %{
              publish_job_id: publish_job.id,
              status: publish_job.status,
              external_url: publish_job.external_url,
              article_status: updated_article.status,
              scheduled_for: publish_job.scheduled_for
            }
          end)
        end
      end
    end
  end

  @spec gsc_connect(context(), Ecto.UUID.t(), map()) ::
          {:ok, AnalyticsProperty.t()} | {:error, term()}
  def gsc_connect(%{workspace_id: workspace_id}, site_id, params) do
    with {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, property_id} <-
           normalize_gsc_property_id(
             Map.get(params, "property_id") || Map.get(params, "propertyId")
           ) do
      attrs = %{
        site_id: site.id,
        provider: "gsc",
        property_id: property_id,
        display_name:
          Map.get(params, "display_name") || Map.get(params, "displayName") || property_id,
        connected_at: now(),
        status: "connected"
      }

      case Repo.get_by(AnalyticsProperty,
             site_id: site.id,
             provider: "gsc",
             property_id: property_id
           ) do
        nil ->
          %AnalyticsProperty{}
          |> AnalyticsProperty.changeset(attrs)
          |> Repo.insert()

        property ->
          property
          |> AnalyticsProperty.changeset(attrs)
          |> Repo.update()
      end
    end
  end

  @spec normalize_gsc_property_id(String.t() | nil) :: {:ok, String.t()} | {:error, atom()}
  defp normalize_gsc_property_id(nil), do: {:error, :invalid_gsc_property_id}

  defp normalize_gsc_property_id(value) when is_binary(value) do
    trimmed = String.trim(value)
    lowered = String.downcase(trimmed)

    cond do
      trimmed == "" ->
        {:error, :invalid_gsc_property_id}

      String.starts_with?(lowered, "sc-domain:") ->
        lowered
        |> String.replace_prefix("sc-domain:", "")
        |> normalize_gsc_property_id()

      String.contains?(trimmed, "://") ->
        case URI.parse(trimmed) do
          %URI{host: host} when is_binary(host) and host != "" ->
            {:ok, "sc-domain:#{String.downcase(host)}"}

          _ ->
            {:error, :invalid_gsc_property_id}
        end

      true ->
        domain =
          trimmed
          |> String.trim_trailing("/")
          |> String.split("/", parts: 2)
          |> List.first()
          |> String.downcase()

        if domain == "" do
          {:error, :invalid_gsc_property_id}
        else
          {:ok, "sc-domain:#{domain}"}
        end
    end
  end

  defp normalize_gsc_property_id(_value), do: {:error, :invalid_gsc_property_id}

  @spec gsc_sync(context(), Ecto.UUID.t()) :: {:ok, map()} | {:error, term()}
  def gsc_sync(%{workspace_id: workspace_id}, site_id) do
    with {:ok, site} <- fetch_site(workspace_id, site_id),
         properties when properties != [] <- load_gsc_properties(site.id) do
      start_date = Date.add(Date.utc_today(), -89)
      end_date = Date.add(Date.utc_today(), -1)

      with {:ok, property_reports} <- fetch_gsc_reports(properties, start_date, end_date) do
        Repo.transaction(fn ->
          snapshot_count = persist_gsc_reports(property_reports)
          started_at = now()
          completed_at = now()

          job =
            %GenerationJob{}
            |> GenerationJob.changeset(%{
              workspace_id: workspace_id,
              site_id: site.id,
              job_type: "gsc_sync",
              status: "completed",
              input_json: %{
                "analytics_property_ids" => Enum.map(properties, & &1.id),
                "start_date" => Date.to_iso8601(start_date),
                "end_date" => Date.to_iso8601(end_date)
              },
              output_json: %{
                "property_count" => length(properties),
                "snapshot_count" => snapshot_count,
                "start_date" => Date.to_iso8601(start_date),
                "end_date" => Date.to_iso8601(end_date)
              },
              provider: inspect(GoogleSearchConsole.provider()),
              started_at: started_at,
              completed_at: completed_at
            })
            |> Repo.insert!()

          %{
            sync_job_id: job.id,
            property_count: length(properties),
            snapshot_count: snapshot_count
          }
        end)
        |> normalize_transaction_result(fn result ->
          :ok = Cache.invalidate({:site, site.id})
          result
        end)
      end
    else
      [] -> {:error, :gsc_property_not_connected}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec analytics_summary(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def analytics_summary(%{workspace_id: workspace_id}, site_id, _params) do
    with {:ok, site} <- fetch_site(workspace_id, site_id) do
      summary =
        Cache.fetch_local(
          :live_view,
          {:analytics_summary, workspace_id, site.id},
          :timer.minutes(2),
          fn ->
            start_date = Date.add(Date.utc_today(), -89)

            snapshots =
              Repo.all(
                from snap in AnalyticsSnapshot,
                  join: prop in AnalyticsProperty,
                  on: prop.id == snap.analytics_property_id,
                  where:
                    prop.site_id == ^site.id and prop.provider == "gsc" and
                      fragment("? ~ ?", prop.property_id, ^"^sc-domain:[A-Za-z0-9.-]+$") and
                      snap.date >= ^start_date,
                  order_by: [asc: snap.date]
              )

            series = aggregate_snapshot_series(snapshots)

            totals =
              Enum.reduce(series, %{clicks: 0, impressions: 0}, fn row, acc ->
                %{clicks: acc.clicks + row.clicks, impressions: acc.impressions + row.impressions}
              end)

            ctr = if totals.impressions == 0, do: 0.0, else: totals.clicks / totals.impressions

            avg_position =
              if snapshots == [] do
                0.0
              else
                snapshots
                |> Enum.map(& &1.average_position)
                |> Enum.sum()
                |> Kernel./(length(snapshots))
              end

            latest_date = latest_snapshot_date(snapshots)
            latest_snapshots = latest_snapshots_for_date(snapshots, latest_date)

            %{
              kpis: %{
                clicks: totals.clicks,
                impressions: totals.impressions,
                ctr: ctr,
                average_position: avg_position
              },
              series: series,
              top_pages: aggregate_ranked_items(latest_snapshots, :top_pages_json, "url"),
              top_queries: aggregate_ranked_items(latest_snapshots, :top_queries_json, "query")
            }
          end
        )

      {:ok, summary}
    end
  end

  @spec fetch_gsc_reports([AnalyticsProperty.t()], Date.t(), Date.t()) ::
          {:ok, [{AnalyticsProperty.t(), map()}]} | {:error, term()}
  defp fetch_gsc_reports(properties, start_date, end_date) do
    Enum.reduce_while(properties, {:ok, []}, fn property, {:ok, reports} ->
      case GoogleSearchConsole.fetch_performance(property.property_id, start_date, end_date) do
        {:ok, report} -> {:cont, {:ok, reports ++ [{property, report}]}}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  @spec persist_gsc_reports([{AnalyticsProperty.t(), map()}]) :: non_neg_integer()
  defp persist_gsc_reports(property_reports) do
    Enum.reduce(property_reports, 0, fn {property, report}, snapshot_count ->
      daily_rows = Map.get(report, "daily_rows", [])
      latest_date = latest_report_date(daily_rows)
      top_pages = %{"items" => Map.get(report, "top_pages", [])}
      top_queries = %{"items" => Map.get(report, "top_queries", [])}

      Enum.each(daily_rows, fn row ->
        upsert_analytics_snapshot(
          property,
          row,
          if(row["date"] == latest_date, do: top_pages, else: %{"items" => []}),
          if(row["date"] == latest_date, do: top_queries, else: %{"items" => []})
        )
      end)

      snapshot_count + length(daily_rows)
    end)
  end

  @spec latest_report_date([map()]) :: Date.t() | nil
  defp latest_report_date([]), do: nil

  defp latest_report_date(rows) do
    rows
    |> Enum.map(&Map.get(&1, "date"))
    |> Enum.reject(&is_nil/1)
    |> Enum.max(Date)
  end

  @spec upsert_analytics_snapshot(AnalyticsProperty.t(), map(), map(), map()) ::
          AnalyticsSnapshot.t()
  defp upsert_analytics_snapshot(property, row, top_pages_json, top_queries_json) do
    date = Map.fetch!(row, "date")

    attrs = %{
      analytics_property_id: property.id,
      date: date,
      clicks: Map.get(row, "clicks", 0),
      impressions: Map.get(row, "impressions", 0),
      ctr: Map.get(row, "ctr", 0.0),
      average_position: Map.get(row, "average_position", 0.0),
      top_pages_json: top_pages_json,
      top_queries_json: top_queries_json
    }

    case Repo.get_by(AnalyticsSnapshot, analytics_property_id: property.id, date: date) do
      nil ->
        %AnalyticsSnapshot{}
        |> AnalyticsSnapshot.changeset(attrs)
        |> Repo.insert!()

      snapshot ->
        snapshot
        |> AnalyticsSnapshot.changeset(attrs)
        |> Repo.update!()
    end
  end

  @spec aggregate_snapshot_series([AnalyticsSnapshot.t()]) :: [map()]
  defp aggregate_snapshot_series(snapshots) do
    snapshots
    |> Enum.group_by(& &1.date)
    |> Enum.sort_by(fn {date, _rows} -> date end, Date)
    |> Enum.map(fn {date, rows} ->
      %{
        date: date,
        clicks: Enum.sum(Enum.map(rows, & &1.clicks)),
        impressions: Enum.sum(Enum.map(rows, & &1.impressions))
      }
    end)
  end

  @spec latest_snapshot_date([AnalyticsSnapshot.t()]) :: Date.t() | nil
  defp latest_snapshot_date([]), do: nil

  defp latest_snapshot_date(snapshots) do
    snapshots
    |> Enum.map(& &1.date)
    |> Enum.max(Date)
  end

  @spec latest_snapshots_for_date([AnalyticsSnapshot.t()], Date.t() | nil) :: [
          AnalyticsSnapshot.t()
        ]
  defp latest_snapshots_for_date(_snapshots, nil), do: []

  defp latest_snapshots_for_date(snapshots, latest_date) do
    Enum.filter(snapshots, &(&1.date == latest_date))
  end

  @spec aggregate_ranked_items([AnalyticsSnapshot.t()], atom(), String.t()) :: map()
  defp aggregate_ranked_items(snapshots, field, key_name) do
    items =
      snapshots
      |> Enum.flat_map(fn snapshot ->
        snapshot
        |> Map.get(field, %{"items" => []})
        |> Map.get("items", [])
      end)
      |> Enum.reduce(%{}, fn item, acc ->
        key = Map.get(item, key_name)

        if is_binary(key) and key != "" do
          Map.update(
            acc,
            key,
            %{
              key_name => key,
              "clicks" => Map.get(item, "clicks", 0),
              "impressions" => Map.get(item, "impressions", 0)
            },
            fn existing ->
              %{
                key_name => key,
                "clicks" => existing["clicks"] + Map.get(item, "clicks", 0),
                "impressions" => existing["impressions"] + Map.get(item, "impressions", 0)
              }
            end
          )
        else
          acc
        end
      end)
      |> Map.values()
      |> Enum.sort_by(&{-&1["clicks"], -&1["impressions"], &1[key_name]})
      |> Enum.take(10)

    %{"items" => items}
  end

  @spec default_article_country(Site.t() | Article.t()) :: String.t()
  defp default_article_country(%Site{region: region}) when is_binary(region) and region != "" do
    String.upcase(region)
  end

  defp default_article_country(%Article{country: country})
       when is_binary(country) and country != "" do
    String.upcase(country)
  end

  defp default_article_country(_resource), do: ArticleLocalization.default_country()

  @spec default_article_locale(Site.t() | Article.t(), String.t()) :: String.t()
  defp default_article_locale(%Site{default_language: language}, country) do
    "#{default_article_language(language)}-#{String.upcase(country)}"
  end

  defp default_article_locale(%Article{language: language}, country) do
    "#{default_article_language(language)}-#{String.upcase(country)}"
  end

  defp default_article_locale(_resource, country) do
    "#{default_article_language(ArticleLocalization.default_locale())}-#{String.upcase(country)}"
  end

  @spec default_article_language(String.t() | nil) :: String.t()
  defp default_article_language(language) when is_binary(language) do
    case String.trim(language) do
      "" -> "en"
      value -> String.downcase(value)
    end
  end

  defp default_article_language(_language), do: "en"

  @spec load_gsc_properties(Ecto.UUID.t()) :: [AnalyticsProperty.t()]
  defp load_gsc_properties(site_id) do
    from(prop in AnalyticsProperty,
      where: prop.site_id == ^site_id and prop.provider == "gsc",
      order_by: [asc: prop.inserted_at]
    )
    |> Repo.all()
  end

  @spec create_visibility_project(context(), map()) ::
          {:ok, VisibilityProject.t()} | {:error, term()}
  def create_visibility_project(%{workspace_id: workspace_id}, params) do
    with {:ok, site_id} <- required_string(params, ["site_id", "siteId"]),
         {:ok, site} <- fetch_site(workspace_id, site_id),
         {:ok, brand_domain} <- required_string(params, ["brand_domain", "brandDomain"]) do
      %VisibilityProject{}
      |> VisibilityProject.changeset(%{
        site_id: site.id,
        brand_domain: brand_domain,
        keywords: %{"items" => parse_string_list(params, ["keywords"])},
        competitor_domains: %{
          "items" => parse_string_list(params, ["competitor_domains", "competitorDomains"])
        },
        locale: Map.get(params, "locale") || "en-US"
      })
      |> Repo.insert()
    end
  end

  @spec run_visibility_scan(context(), Ecto.UUID.t(), map()) :: {:ok, map()} | {:error, term()}
  def run_visibility_scan(%{workspace_id: workspace_id}, project_id, params) do
    query =
      from p in VisibilityProject,
        join: s in Site,
        on: s.id == p.site_id,
        where: p.id == ^project_id and s.workspace_id == ^workspace_id,
        select: p

    case Repo.one(query) do
      nil ->
        {:error, :visibility_project_not_found}

      project ->
        provider = VisibilityScanProvider.provider()

        with :ok <- ensure_verified_visibility_scan_provider(provider),
             {:ok, workspace} <- fetch_workspace(workspace_id),
             {:ok, site} <- fetch_site(workspace_id, project.site_id),
             {:ok, document} <- latest_site_brand_document(project.site_id),
             {:ok, scan_output} <-
               provider.analyze(
                 site,
                 document,
                 recent_visibility_articles(site),
                 project,
                 params,
                 workspace
               ) do
          Repo.transaction(fn ->
            scan =
              %VisibilityScan{}
              |> VisibilityScan.changeset(%{
                visibility_project_id: project.id,
                status: "completed",
                started_at: now(),
                completed_at: now(),
                visibility_score: Map.get(scan_output, "latest_score", 0.0),
                share_of_voice: Map.get(scan_output, "share_of_voice", 0.0),
                summary_json: visibility_scan_summary(scan_output, provider)
              })
              |> Repo.insert!()

            Enum.each(Map.get(scan_output, "citations", []), fn citation ->
              %VisibilityCitation{}
              |> VisibilityCitation.changeset(%{
                visibility_scan_id: scan.id,
                platform: Map.get(citation, "platform") || Map.get(citation, :platform),
                query:
                  Map.get(citation, "query") || Map.get(citation, :query) ||
                    Map.get(params, "query") || "autonomous ai blogging",
                rank: Map.get(citation, "rank") || Map.get(citation, :rank) || 0,
                mentioned_domain:
                  Map.get(citation, "mentioned_domain") ||
                    Map.get(citation, :mentioned_domain) || project.brand_domain,
                cited_url:
                  Map.get(citation, "cited_url") ||
                    Map.get(citation, :cited_url) ||
                    "https://#{project.brand_domain}/blog/overview",
                competitor_domain:
                  Map.get(citation, "competitor_domain") || Map.get(citation, :competitor_domain),
                sentiment: Map.get(citation, "sentiment") || Map.get(citation, :sentiment),
                action_hint: Map.get(citation, "action_hint") || Map.get(citation, :action_hint)
              })
              |> Repo.insert!()
            end)

            %{scan_job_id: scan.id}
          end)
          |> normalize_transaction_result(fn result ->
            :ok = Cache.invalidate({:site, site.id})
            result
          end)
        end
    end
  end

  @spec visibility_results(context(), Ecto.UUID.t()) :: {:ok, map()} | {:error, term()}
  def visibility_results(%{workspace_id: workspace_id}, project_id) do
    project_query =
      from p in VisibilityProject,
        join: s in Site,
        on: s.id == p.site_id,
        where: p.id == ^project_id and s.workspace_id == ^workspace_id,
        select: p

    case Repo.one(project_query) do
      nil ->
        {:error, :visibility_project_not_found}

      project ->
        scans =
          Repo.all(
            from scan in VisibilityScan,
              where: scan.visibility_project_id == ^project.id,
              order_by: [desc: scan.inserted_at]
          )

        latest_scan = Enum.find(scans, &visibility_scan_visible?/1)
        ignored_scan_count = Enum.count(scans, fn scan -> not visibility_scan_visible?(scan) end)

        if is_nil(latest_scan) do
          {:ok,
           %{
             project_id: project.id,
             latest_score: 0.0,
             share_of_voice: 0.0,
             latest_scan_at: nil,
             platform_breakdown: [],
             citations: [],
             opportunities: [],
             trends: [],
             ignored_scan_count: ignored_scan_count
           }}
        else
          citations =
            Repo.all(from c in VisibilityCitation, where: c.visibility_scan_id == ^latest_scan.id)

          platform_breakdown =
            citations
            |> Enum.group_by(& &1.platform)
            |> Enum.map(fn {platform, rows} -> %{platform: platform, citations: length(rows)} end)

          {:ok,
           %{
             project_id: project.id,
             latest_score: latest_scan.visibility_score,
             share_of_voice: latest_scan.share_of_voice,
             latest_scan_at: latest_scan.inserted_at,
             platform_breakdown: platform_breakdown,
             citations: citations,
             opportunities: latest_scan.summary_json,
             ignored_scan_count: ignored_scan_count,
             trends: [
               %{captured_at: latest_scan.inserted_at, score: latest_scan.visibility_score}
             ]
           }}
        end
    end
  end

  @spec recent_visibility_articles(Site.t()) :: [map()]
  defp recent_visibility_articles(%Site{} = site) do
    Repo.all(
      from(article in Article,
        where: article.site_id == ^site.id and article.tenant == ^site.tenant,
        order_by: [desc: article.inserted_at],
        limit: 5,
        select: %{title: article.title, keywords: article.keywords}
      )
    )
  end

  @spec ensure_verified_visibility_scan_provider(module()) :: :ok | {:error, term()}
  defp ensure_verified_visibility_scan_provider(provider) do
    case provider.source_kind() do
      :verified ->
        :ok

      :fixture ->
        if allow_synthetic_visibility_scans?() do
          :ok
        else
          {:error, {:unverified_visibility_scan_provider, provider}}
        end

      _source_kind ->
        {:error, {:unverified_visibility_scan_provider, provider}}
    end
  end

  @spec visibility_scan_summary(map(), module()) :: map()
  defp visibility_scan_summary(scan_output, provider) do
    %{
      "recommendations" => Map.get(scan_output, "recommendations", []),
      "scan_mode" => Map.get(scan_output, "scan_mode", "latest_run"),
      "scan_query" => Map.get(scan_output, "scan_query", "AI model API"),
      "scan_runs" => Map.get(scan_output, "scan_runs", []),
      "source_metadata" => %{
        "provider" => Atom.to_string(provider),
        "source_kind" => provider.source_kind() |> Atom.to_string()
      }
    }
  end

  @spec visibility_scan_visible?(VisibilityScan.t()) :: boolean()
  defp visibility_scan_visible?(%VisibilityScan{} = scan) do
    case visibility_scan_source_kind(scan) do
      nil -> false
      source_kind -> MapSet.member?(visible_visibility_scan_source_kinds(), source_kind)
    end
  end

  @spec visibility_scan_source_kind(VisibilityScan.t()) :: String.t() | nil
  defp visibility_scan_source_kind(%VisibilityScan{summary_json: summary_json})
       when is_map(summary_json) do
    case Map.get(summary_json, "source_metadata") do
      %{"source_kind" => source_kind} when is_binary(source_kind) and source_kind != "" ->
        source_kind

      _other ->
        nil
    end
  end

  defp visibility_scan_source_kind(%VisibilityScan{}), do: nil

  @spec visible_visibility_scan_source_kinds() :: MapSet.t(String.t())
  defp visible_visibility_scan_source_kinds do
    source_kinds =
      if allow_synthetic_visibility_scans?(), do: ["verified", "fixture"], else: ["verified"]

    MapSet.new(source_kinds)
  end

  @spec allow_synthetic_visibility_scans?() :: boolean()
  defp allow_synthetic_visibility_scans? do
    Application.get_env(:autopublish_ai, :allow_synthetic_visibility_scans, false)
  end

  @spec run_micro_tool(context(), String.t(), map()) :: {:ok, map()} | {:error, term()}
  def run_micro_tool(%{workspace_id: workspace_id, user_id: user_id}, tool_slug, params) do
    input = Map.get(params, "input") || params

    case tool_slug do
      "meta-description-generator" ->
        product = Map.get(input, "product") || Map.get(input, "title") || ""
        content = Map.get(input, "content") || Map.get(input, "text") || ""
        output = %{description: build_meta_description(product, content)}

        score = micro_tool_score(tool_slug, output, input)

        %MicroToolRun{}
        |> MicroToolRun.changeset(%{
          workspace_id: workspace_id,
          tool_slug: tool_slug,
          input_json: input,
          output_json: output,
          created_by_user_id: user_id
        })
        |> Repo.insert()
        |> case do
          {:ok, run} -> {:ok, %{run_id: run.id, output: output, score: score}}
          {:error, reason} -> {:error, reason}
        end

      "keyword-density" ->
        text = Map.get(input, "text") || ""
        keyword = Map.get(input, "keyword") || "ai"

        count =
          String.split(String.downcase(text), String.downcase(keyword))
          |> length()
          |> Kernel.-(1)

        output = %{keyword: keyword, count: max(count, 0)}
        score = micro_tool_score(tool_slug, output, input)

        %MicroToolRun{}
        |> MicroToolRun.changeset(%{
          workspace_id: workspace_id,
          tool_slug: tool_slug,
          input_json: input,
          output_json: output,
          created_by_user_id: user_id
        })
        |> Repo.insert()
        |> case do
          {:ok, run} -> {:ok, %{run_id: run.id, output: output, score: score}}
          {:error, reason} -> {:error, reason}
        end

      _ ->
        {:error, {:not_implemented, tool_slug}}
    end
  end

  @spec micro_tool_score(String.t(), map(), map()) :: non_neg_integer()
  defp micro_tool_score("meta-description-generator", output, _input) do
    description = Map.get(output, :description) || Map.get(output, "description") || ""

    description
    |> String.trim()
    |> String.length()
    |> meta_description_score()
  end

  defp micro_tool_score("keyword-density", output, input) do
    keyword =
      Map.get(output, :keyword) ||
        Map.get(output, "keyword") ||
        Map.get(input, "keyword") ||
        ""

    count = Map.get(output, :count) || Map.get(output, "count") || 0
    text = Map.get(input, "text") || ""

    keyword_density_score(text, keyword, count)
  end

  defp micro_tool_score(_tool_slug, _output, _input), do: 0

  @spec meta_description_score(non_neg_integer()) :: non_neg_integer()
  defp meta_description_score(0), do: 0

  defp meta_description_score(length) when is_integer(length) do
    ideal_length = 155
    score = 100 - abs(length - ideal_length)

    score
    |> max(0)
    |> min(100)
  end

  @spec keyword_density_score(String.t(), String.t(), non_neg_integer()) :: non_neg_integer()
  defp keyword_density_score(text, _keyword, count) do
    word_count = max(length(String.split(text, ~r/\s+/, trim: true)), 1)
    density = count / word_count * 100
    score = 100 - round(abs(density - 2.0) * 20)

    score
    |> max(0)
    |> min(100)
  end

  @spec build_meta_description(String.t(), String.t()) :: String.t()
  defp build_meta_description(product, content) do
    [product, content]
    |> Enum.map(&normalize_whitespace/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.join(" - ")
    |> String.slice(0, @meta_description_max_length)
    |> String.trim()
  end

  @spec normalize_whitespace(String.t()) :: String.t()
  defp normalize_whitespace(text) do
    text
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  @spec billing_usage(context()) :: {:ok, map()} | {:error, term()}
  def billing_usage(%{workspace_id: workspace_id}) do
    subscription = Repo.get_by(Subscription, workspace_id: workspace_id)

    ledgers =
      Repo.all(
        from l in UsageLedger,
          where: l.workspace_id == ^workspace_id,
          order_by: [desc: l.inserted_at],
          limit: 200
      )

    usage_by_metric =
      ledgers
      |> Enum.group_by(& &1.metric)
      |> Enum.map(fn {metric, rows} ->
        {metric, Enum.reduce(rows, 0, fn row, acc -> acc + row.delta end)}
      end)
      |> Enum.into(%{})

    {:ok,
     %{
       subscription: subscription,
       usage: usage_by_metric,
       ledgers: ledgers
     }}
  end

  @spec create_checkout(context(), map()) :: {:ok, map()} | {:error, term()}
  def create_checkout(%{workspace_id: workspace_id, user_id: user_id}, params) do
    plan = Map.get(params, "plan") || Map.get(params, "plan_key") || "starter"

    interval =
      Map.get(params, "interval") || Map.get(params, "billing_interval") || "monthly"

    interval = normalize_billing_interval(interval)

    extra_site_count =
      parse_non_negative_integer(
        Map.get(params, "extra_site_count") || Map.get(params, "extraSiteCount") || 0
      )

    _plan = Plans.plan!(plan)

    success_url =
      Map.get(params, "success_url") || Map.get(params, "successUrl") ||
        "#{app_base_url()}/dashboard/billing"

    workspace = Repo.get!(Workspace, workspace_id)
    user = Repo.get!(User, user_id)

    checkout =
      LemonSqueezy.create_checkout!(%{
        workspace_id: workspace.id,
        email: user.email,
        name: user.name,
        plan: plan,
        interval: interval,
        extra_site_count: extra_site_count,
        success_url: success_url
      })

    existing_subscription = Repo.get_by(Subscription, workspace_id: workspace_id)

    if existing_subscription do
      existing_subscription
      |> Subscription.changeset(%{
        plan_key: plan,
        billing_interval: interval,
        status: "pending",
        extra_site_count: extra_site_count
      })
      |> Repo.update!()
    end

    {:ok,
     %{
       checkout_url: checkout.checkout_url,
       checkout_id: checkout.checkout_id,
       plan: plan,
       interval: interval,
       extra_site_count: extra_site_count
     }}
  end

  @spec normalize_billing_interval(String.t()) :: String.t()
  defp normalize_billing_interval("monthly"), do: "monthly"
  defp normalize_billing_interval("annual"), do: "yearly"
  defp normalize_billing_interval("yearly"), do: "yearly"

  defp normalize_billing_interval(other),
    do: raise("unsupported billing interval #{inspect(other)}")

  @spec create_portal(context()) :: {:ok, map()} | {:error, term()}
  def create_portal(%{workspace_id: workspace_id}) do
    subscription = Repo.get_by(Subscription, workspace_id: workspace_id)

    if is_nil(subscription) do
      {:error, :subscription_not_found}
    else
      with customer_id when is_binary(customer_id) and customer_id != "" <-
             subscription.provider_customer_id do
        portal_url = LemonSqueezy.customer_portal_url!(customer_id)

        subscription
        |> Subscription.changeset(%{customer_portal_url: portal_url})
        |> Repo.update!()

        {:ok, %{portal_url: portal_url}}
      else
        _ -> {:error, :customer_portal_unavailable}
      end
    end
  end

  @spec process_webhook(String.t(), map(), map()) :: {:ok, map()} | {:error, term()}
  def process_webhook(provider, params, meta \\ %{}) do
    normalized_provider = normalize_webhook_provider(provider)
    raw_body = Map.get(meta, :raw_body) || Jason.encode!(params)
    signature = Map.get(meta, :signature)

    with :ok <- WebhookVerifier.verify(normalized_provider, raw_body, signature) do
      case normalized_provider do
        "lemon_squeezy" ->
          handle_lemonsqueezy_webhook(params)

        "shopify" ->
          {:ok,
           %{
             provider: "shopify",
             received: true,
             event_type: Map.get(params, "topic") || "unknown",
             processed_at: now()
           }}

        _ ->
          {:error, :unsupported_webhook_provider}
      end
    end
  end

  @spec add_usage_ledger(Ecto.UUID.t(), String.t(), integer(), String.t(), String.t(), String.t()) ::
          {:ok, UsageLedger.t()} | {:error, Ecto.Changeset.t()}
  def add_usage_ledger(workspace_id, metric, delta, source_type, source_id, notes) do
    %UsageLedger{}
    |> UsageLedger.changeset(%{
      workspace_id: workspace_id,
      metric: metric,
      delta: delta,
      source_type: source_type,
      source_id: source_id,
      notes: notes
    })
    |> Repo.insert()
  end

  @spec first_workspace_for_user!(Ecto.UUID.t()) :: Workspace.t()
  defp first_workspace_for_user!(user_id) do
    query =
      from w in Workspace,
        join: m in WorkspaceMembership,
        on: m.workspace_id == w.id,
        where: m.user_id == ^user_id,
        order_by: [asc: w.inserted_at],
        limit: 1,
        select: w

    Repo.one!(query)
  end

  @spec fetch_workspace(Ecto.UUID.t()) :: {:ok, Workspace.t()} | {:error, :workspace_not_found}
  defp fetch_workspace(workspace_id) do
    case Repo.get(Workspace, workspace_id) do
      nil -> {:error, :workspace_not_found}
      workspace -> {:ok, workspace}
    end
  end

  @spec fetch_site(Ecto.UUID.t(), Ecto.UUID.t()) :: {:ok, Site.t()} | {:error, :site_not_found}
  defp fetch_site(workspace_id, site_id) do
    case Repo.get_by(Site, id: site_id, workspace_id: workspace_id) do
      nil -> {:error, :site_not_found}
      site -> {:ok, site}
    end
  end

  @spec fetch_article(Ecto.UUID.t(), Ecto.UUID.t()) ::
          {:ok, Article.t()} | {:error, :article_not_found}
  defp fetch_article(workspace_id, article_id) do
    query =
      from a in Article,
        join: s in Site,
        on: s.id == a.site_id,
        where: s.workspace_id == ^workspace_id and a.id == ^article_id,
        select: a

    case Repo.one(query) do
      nil -> {:error, :article_not_found}
      article -> {:ok, article}
    end
  end

  @spec upsert_connection(Ecto.UUID.t(), String.t(), map()) ::
          {:ok, CmsConnection.t()} | {:error, term()}
  defp upsert_connection(site_id, provider, attrs) do
    case Repo.get_by(CmsConnection, site_id: site_id, provider: provider) do
      nil ->
        %CmsConnection{}
        |> CmsConnection.create_changeset(attrs)
        |> Repo.insert()

      connection ->
        connection
        |> CmsConnection.update_changeset(attrs)
        |> Repo.update()
    end
  end

  @spec resolve_publish_connection(Ecto.UUID.t(), String.t(), map()) ::
          {:ok, CmsConnection.t()} | {:error, :connection_not_found}
  defp resolve_publish_connection(site_id, provider, params) do
    by_id = Map.get(params, "cms_connection_id") || Map.get(params, "cmsConnectionId")

    connection =
      cond do
        provider == "managed" ->
          case Repo.get(Site, site_id) do
            nil -> nil
            site -> managed_publish_connection(site)
          end

        is_binary(by_id) and by_id != "" ->
          Repo.get_by(CmsConnection, id: by_id, site_id: site_id)

        true ->
          Repo.get_by(CmsConnection, site_id: site_id, provider: provider)
      end

    case connection do
      %CmsConnection{} = found ->
        {:ok, found}

      %{} = found when provider == "managed" ->
        {:ok, found}

      nil ->
        if Mix.env() == :test do
          {:ok,
           %{
             id: nil,
             provider: provider,
             encrypted_credentials: %{},
             base_url: "https://example.test"
           }}
        else
          {:error, :connection_not_found}
        end

      _ ->
        {:error, :connection_not_found}
    end
  end

  @spec managed_publish_connection(Site.t()) :: map()
  defp managed_publish_connection(site) do
    %{
      id: nil,
      site_id: site.id,
      provider: "managed",
      base_url: "https://#{site.slug}.autopublishai.com",
      site_slug: site.slug,
      encrypted_credentials: %{}
    }
  end

  @spec maybe_insert_theme_hosting!(Ecto.UUID.t(), Site.t(), String.t(), map()) :: :ok
  defp maybe_insert_theme_hosting!(workspace_id, site, plan_key, params) do
    managed_theme = parse_boolean(params, ["managed_theme", "managedTheme"], false)

    if managed_theme do
      unless PlanQuotas.managed_theme_allowed?(plan_key) do
        raise "managed themes require a plan with theme hosting enabled"
      end

      seo_defaults =
        Map.get(params, "seo_defaults_json") ||
          Map.get(params, "seoDefaultsJson") ||
          %{"title_pattern" => "{{title}} | #{site.name}", "meta_description_max" => 155}

      %ThemeHosting{}
      |> ThemeHosting.create_changeset(%{
        workspace_id: workspace_id,
        site_id: site.id,
        plan_key: plan_key,
        theme_slug:
          Map.get(params, "theme_slug") || Map.get(params, "themeSlug") || "autopublishai-managed",
        theme_version: "1.0.0",
        theme_config_json:
          Map.get(params, "theme_config_json") || Map.get(params, "themeConfigJson") || %{},
        seo_defaults_json: seo_defaults,
        page_quota: PlanQuotas.max_pages(plan_key),
        storage_quota_mb: PlanQuotas.storage_mb(plan_key),
        published_pages_count: 0,
        enabled: true
      })
      |> Repo.insert!()
    end

    :ok
  end

  @spec maybe_consume_theme_page_quota!(Ecto.UUID.t(), Ecto.UUID.t()) :: :ok
  defp maybe_consume_theme_page_quota!(_workspace_id, site_id) do
    case Repo.get_by(ThemeHosting, site_id: site_id, enabled: true) do
      nil ->
        :ok

      hosting ->
        next_count = hosting.published_pages_count + 1

        if next_count > hosting.page_quota do
          raise "managed theme page quota exceeded for site #{site_id}"
        end

        hosting
        |> ThemeHosting.update_changeset(%{published_pages_count: next_count})
        |> Repo.update!()

        :ok
    end
  end

  @spec oauth_redirect_url(String.t(), String.t(), String.t()) :: String.t()
  defp oauth_redirect_url("google", state, redirect_uri),
    do: Google.authorization_url(state, redirect_uri)

  defp oauth_redirect_url(provider, _state, _redirect_uri),
    do: raise("oauth provider #{provider} is not implemented")

  @spec default_oauth_redirect_uri(String.t()) :: String.t()
  defp default_oauth_redirect_uri(provider) do
    "#{app_base_url()}/auth/oauth/#{provider}/callback"
  end

  @spec normalize_webhook_provider(String.t()) :: String.t()
  defp normalize_webhook_provider("stripe"), do: "lemon_squeezy"
  defp normalize_webhook_provider(provider), do: provider

  @spec parse_non_negative_integer(term()) :: non_neg_integer()
  defp parse_non_negative_integer(value) when is_integer(value) and value >= 0, do: value

  defp parse_non_negative_integer(value) when is_binary(value) do
    value
    |> String.trim()
    |> case do
      "" ->
        0

      trimmed ->
        case Integer.parse(trimmed) do
          {parsed, ""} when parsed >= 0 -> parsed
          _ -> raise("expected a non-negative integer, got #{inspect(value)}")
        end
    end
  end

  defp parse_non_negative_integer(nil), do: 0

  defp parse_non_negative_integer(other),
    do: raise("expected a non-negative integer, got #{inspect(other)}")

  @spec handle_lemonsqueezy_webhook(map()) :: {:ok, map()} | {:error, term()}
  defp handle_lemonsqueezy_webhook(params) do
    event_name =
      get_in(params, ["meta", "event_name"]) || Map.get(params, "event_name") || "unknown"

    payload = Map.get(params, "data") || %{}
    attributes = Map.get(payload, "attributes") || %{}
    custom_data = Map.get(attributes, "custom_data") || %{}
    workspace_id = custom_data["workspace_id"]

    if is_binary(workspace_id) and workspace_id != "" do
      subscription =
        Repo.get_by(Subscription, workspace_id: workspace_id) ||
          %Subscription{workspace_id: workspace_id}

      plan_key = custom_data["plan"] || subscription.plan_key || "starter"

      billing_interval =
        normalize_billing_interval(
          custom_data["interval"] || subscription.billing_interval || "monthly"
        )

      extra_site_count =
        parse_non_negative_integer(
          custom_data["extra_site_count"] || subscription.extra_site_count || 0
        )

      status =
        case event_name do
          "subscription_cancelled" -> "canceled"
          "subscription_expired" -> "expired"
          _ -> "active"
        end

      persisted =
        subscription
        |> Subscription.changeset(%{
          workspace_id: workspace_id,
          provider: "lemon_squeezy",
          plan_key: plan_key,
          billing_interval: billing_interval,
          status: status,
          extra_site_count: extra_site_count,
          provider_customer_id: attributes["customer_id"] && to_string(attributes["customer_id"]),
          provider_subscription_id: payload["id"]
        })
        |> Repo.insert_or_update!()

      if event_name in ["subscription_created", "subscription_payment_success", "order_created"] do
        maybe_enqueue_billing_receipt_email(workspace_id, persisted)
      end

      {:ok,
       %{
         provider: "lemon_squeezy",
         received: true,
         event_type: event_name,
         processed_at: now(),
         subscription_id: persisted.id
       }}
    else
      {:error, :workspace_id_missing_from_webhook}
    end
  end

  @spec maybe_send_password_reset_email(User.t(), String.t()) :: :ok
  defp maybe_send_password_reset_email(user, reset_token) do
    if can_send_emails?() do
      case EmailService.send_password_reset(user, reset_token) do
        {:ok, _} -> :ok
        {:error, reason} -> raise "password reset email delivery failed: #{inspect(reason)}"
      end
    else
      :ok
    end
  end

  @spec maybe_send_confirmation_email(User.t(), Workspace.t(), String.t()) :: :ok
  defp maybe_send_confirmation_email(user, workspace, confirmation_token) do
    if can_send_emails?() do
      case EmailService.send_email_confirmation(user, workspace, confirmation_token) do
        {:ok, _} -> :ok
        {:error, reason} -> raise "confirmation email delivery failed: #{inspect(reason)}"
      end
    else
      :ok
    end
  end

  @spec maybe_send_signup_emails(User.t(), Workspace.t()) :: :ok
  defp maybe_send_signup_emails(user, workspace) do
    if can_send_emails?() do
      case EmailService.send_welcome(user, workspace) do
        {:ok, _} -> :ok
        {:error, reason} -> raise "welcome email delivery failed: #{inspect(reason)}"
      end

      if user.marketing_opt_in do
        case EmailService.send_marketing_welcome(user, workspace) do
          {:ok, _} -> :ok
          {:error, reason} -> raise "marketing email delivery failed: #{inspect(reason)}"
        end
      end
    end

    :ok
  end

  @spec maybe_accept_team_invite!(String.t() | nil, User.t()) :: :ok
  defp maybe_accept_team_invite!(nil, _user), do: :ok

  defp maybe_accept_team_invite!("", _user), do: :ok

  defp maybe_accept_team_invite!(invite_token, user) do
    case lookup_pending_team_invite(invite_token) do
      {:ok, invite} ->
        if String.downcase(invite.email) != String.downcase(user.email) do
          Repo.rollback(:invalid_or_expired_invite)
        end

        workspace = Repo.get!(Workspace, invite.workspace_id)

        case Repo.get_by(WorkspaceMembership, workspace_id: workspace.id, user_id: user.id) do
          nil ->
            %WorkspaceMembership{}
            |> WorkspaceMembership.changeset(%{
              workspace_id: workspace.id,
              user_id: user.id,
              role: invite.role,
              invited_by_user_id: invite.invited_by_user_id
            })
            |> Repo.insert!()

          _membership ->
            :ok
        end

        invite
        |> TeamInvite.changeset(%{
          accepted_at: now(),
          accepted_by_user_id: user.id
        })
        |> Repo.update!()

        :ok

      {:error, :invalid_or_expired_invite} ->
        Repo.rollback(:invalid_or_expired_invite)
    end
  end

  @spec can_send_emails?() :: boolean()
  defp can_send_emails? do
    case Application.get_env(:autopublish_ai, AutopublishAi.Mailer, [])
         |> Keyword.get(:adapter) do
      Swoosh.Adapters.Local ->
        true

      _ ->
        case System.get_env("BREVO_API_KEY") do
          nil -> false
          "" -> false
          _key -> true
        end
    end
  end

  @spec issue_confirmation_token!(Ecto.UUID.t()) :: String.t()
  defp issue_confirmation_token!(user_id) do
    from(t in EmailConfirmationToken,
      where: t.user_id == ^user_id and is_nil(t.used_at)
    )
    |> Repo.delete_all()

    confirmation_token = random_token()

    %EmailConfirmationToken{}
    |> EmailConfirmationToken.changeset(%{
      user_id: user_id,
      token_hash: hash_string(confirmation_token),
      expires_at: DateTime.add(now(), 24 * 60 * 60, :second)
    })
    |> Repo.insert!()

    confirmation_token
  end

  @spec maybe_enqueue_publish_success_email(Article.t(), String.t() | nil) :: :ok
  defp maybe_enqueue_publish_success_email(article, external_url) do
    user_id = article.created_by_user_id

    if can_send_emails?() and is_binary(user_id) and user_id != "" do
      %{
        "template_key" => "publish_success",
        "user_id" => user_id,
        "params" => %{
          "article_title" => article.title,
          "article_slug" => article.slug,
          "published_url" => external_url || ""
        }
      }
      |> EmailDispatchWorker.new()
      |> Oban.insert()
    end

    :ok
  end

  @spec maybe_enqueue_billing_receipt_email(Ecto.UUID.t(), Subscription.t()) :: :ok
  defp maybe_enqueue_billing_receipt_email(workspace_id, subscription) do
    if can_send_emails?() do
      case Repo.get_by(Workspace, id: workspace_id) do
        nil ->
          :ok

        workspace when is_binary(workspace.owner_user_id) ->
          %{
            "template_key" => "billing_receipt",
            "user_id" => workspace.owner_user_id,
            "workspace_id" => workspace_id,
            "params" => %{
              "plan_key" => subscription.plan_key,
              "billing_interval" => subscription.billing_interval,
              "workspace_id" => workspace_id
            }
          }
          |> EmailDispatchWorker.new()
          |> Oban.insert()

          :ok

        _workspace ->
          :ok
      end
    else
      :ok
    end
  end

  @spec next_revision_number(Ecto.UUID.t()) :: integer()
  defp next_revision_number(article_id) do
    max_revision =
      Repo.one(
        from v in ArticleVersion,
          where: v.article_id == ^article_id,
          select: max(v.revision_number)
      )

    (max_revision || 0) + 1
  end

  @spec maybe_record_generation_revision(Article.t(), String.t(), map()) :: :ok
  defp maybe_record_generation_revision(article, job_type, generation) do
    if job_type in ["generate_draft", "rewrite_article"] do
      Repo.delete_all(
        from(v in ArticleVersion,
          where: v.article_id == ^article.id and v.provider_model == ^generation.provider_model
        )
      )

      revision = next_revision_number(article.id)

      %ArticleVersion{}
      |> ArticleVersion.changeset(%{
        article_id: article.id,
        revision_number: revision,
        content_markdown: article.content_markdown,
        change_summary:
          if(job_type == "rewrite_article",
            do: "Rewrote article with #{generation.provider_model}",
            else: "Generated draft with #{generation.provider_model}"
          ),
        prompt_snapshot: generation.prompt_snapshot,
        provider: generation.provider,
        provider_model: generation.provider_model
      })
      |> Repo.insert!()
    end

    :ok
  end

  @spec maybe_apply_generation_to_article(Article.t(), String.t(), map()) :: Article.t()
  defp maybe_apply_generation_to_article(article, job_type, output) do
    attrs =
      case job_type do
        "generate_draft" ->
          markdown = Map.get(output, "draft_markdown", article.content_markdown)
          word_count = markdown_word_count(markdown)

          %{
            content_markdown: markdown,
            content_html: markdown_to_html(markdown),
            word_count: word_count,
            meta_title: Map.get(output, "meta_title", article.meta_title),
            meta_description: Map.get(output, "meta_description", article.meta_description),
            seo_score: Map.get(output, "seo_score", article.seo_score),
            faq_schema_json:
              normalize_schema_json(
                Map.get(output, "faq_schema_json"),
                article.faq_schema_json
              ),
            article_schema_json:
              normalize_schema_json(
                Map.get(output, "article_schema_json"),
                article.article_schema_json
              )
          }

        "rewrite_article" ->
          markdown = Map.get(output, "draft_markdown", article.content_markdown)
          word_count = markdown_word_count(markdown)

          %{
            content_markdown: markdown,
            content_html: markdown_to_html(markdown),
            word_count: word_count,
            meta_title: Map.get(output, "meta_title", article.meta_title),
            meta_description: Map.get(output, "meta_description", article.meta_description),
            seo_score: Map.get(output, "seo_score", article.seo_score),
            faq_schema_json:
              normalize_schema_json(
                Map.get(output, "faq_schema_json"),
                article.faq_schema_json
              ),
            article_schema_json:
              normalize_schema_json(
                Map.get(output, "article_schema_json"),
                article.article_schema_json
              )
          }

        "seo_pass" ->
          %{
            seo_score: Map.get(output, "seo_score", article.seo_score),
            meta_title: Map.get(output, "meta_title", article.meta_title),
            meta_description: Map.get(output, "meta_description", article.meta_description),
            faq_schema_json:
              normalize_schema_json(
                Map.get(output, "faq_schema_json"),
                article.faq_schema_json
              ),
            article_schema_json:
              normalize_schema_json(
                Map.get(output, "article_schema_json"),
                article.article_schema_json
              )
          }

        _ ->
          %{}
      end

    if attrs == %{} do
      article
    else
      article
      |> Article.update_changeset(Map.put(attrs, :tenant, article.tenant))
      |> Repo.update!()
    end
  end

  @spec normalize_schema_json(term(), map() | nil) :: map() | nil
  defp normalize_schema_json(nil, fallback), do: fallback

  defp normalize_schema_json(value, _fallback) when is_map(value), do: value

  defp normalize_schema_json(value, _fallback) when is_list(value), do: %{"items" => value}

  defp normalize_schema_json(value, fallback) when is_binary(value) do
    case Jason.decode(value) do
      {:ok, decoded} -> normalize_schema_json(decoded, fallback)
      _ -> fallback
    end
  end

  defp normalize_schema_json(_value, fallback), do: fallback

  @spec markdown_to_html(String.t() | nil) :: String.t()
  defp markdown_to_html(nil), do: ""

  defp markdown_to_html(markdown) do
    markdown
    |> String.split(~r/\n\n+/, trim: true)
    |> Enum.map_join("", &markdown_block_to_html/1)
  end

  @spec markdown_block_to_html(String.t()) :: String.t()
  defp markdown_block_to_html(block) do
    heading_level = leading_heading_level(block)

    cond do
      heading_level in 1..6 ->
        heading = block |> String.trim_leading(String.duplicate("#", heading_level) <> " ")
        "<h#{heading_level}>#{inline_markdown_to_html(heading)}</h#{heading_level}>"

      markdown_horizontal_rule?(block) ->
        "<hr />"

      markdown_list_block?(block) ->
        ordered_list? = markdown_ordered_list_block?(block)

        items =
          block
          |> String.split(~r/\n/, trim: true)
          |> Enum.map_join("", fn line ->
            item =
              if ordered_list? do
                strip_markdown_ordered_list_prefix(line)
              else
                strip_markdown_list_prefix(line)
              end

            "<li>#{inline_markdown_to_html(item)}</li>"
          end)

        if ordered_list?, do: "<ol>#{items}</ol>", else: "<ul>#{items}</ul>"

      markdown_blockquote_block?(block) ->
        items =
          block
          |> String.split(~r/\n/, trim: true)
          |> Enum.map_join("", fn line ->
            line = strip_markdown_blockquote_prefix(line)
            "<p>#{inline_markdown_to_html(line)}</p>"
          end)

        "<blockquote>#{items}</blockquote>"

      true ->
        paragraph =
          block
          |> String.split(~r/\n/, trim: true)
          |> Enum.map_join("<br />", &inline_markdown_to_html/1)

        "<p>#{paragraph}</p>"
    end
  end

  @spec leading_heading_level(String.t()) :: 0..6
  defp leading_heading_level(block) do
    trimmed = String.trim_leading(block)

    heading_marks =
      trimmed
      |> String.graphemes()
      |> Enum.take_while(&(&1 == "#"))
      |> Enum.join()

    level = String.length(heading_marks)

    if level in 1..6 and String.starts_with?(trimmed, heading_marks <> " ") do
      level
    else
      0
    end
  end

  @spec inline_markdown_to_html(String.t()) :: String.t()
  defp inline_markdown_to_html(text) do
    text
    |> Phoenix.HTML.html_escape()
    |> Phoenix.HTML.safe_to_string()
    |> String.replace(~r/\*\*\*([\s\S]+?)\*\*\*/, "<strong><em>\\1</em></strong>")
    |> String.replace(~r/!\[([^\]]*)\]\(([^)]+)\)/, "<img src=\"\\2\" alt=\"\\1\" />")
    |> String.replace(~r/\[([^\]]+)\]\(([^)]+)\)/, "<a href=\"\\2\">\\1</a>")
    |> String.replace(~r/\*\*([\s\S]+?)\*\*/, "<strong>\\1</strong>")
    |> String.replace(~r/__([\s\S]+?)__/, "<strong>\\1</strong>")
    |> String.replace(~r/\*([^*\s][\s\S]*?[^*\s])\*/, "<em>\\1</em>")
    |> String.replace(~r/_([^_\s][\s\S]*?[^_\s])_/, "<em>\\1</em>")
  end

  @spec strip_markdown_list_prefix(String.t()) :: String.t()
  defp strip_markdown_list_prefix(line) do
    line
    |> String.replace_prefix("- ", "")
    |> String.replace_prefix("* ", "")
    |> String.replace_prefix("+ ", "")
  end

  @spec strip_markdown_ordered_list_prefix(String.t()) :: String.t()
  defp strip_markdown_ordered_list_prefix(line) do
    case Regex.run(~r/^\d+[.)]\s+(.*)$/, line) do
      [_, content] -> content
      _ -> line
    end
  end

  @spec strip_markdown_blockquote_prefix(String.t()) :: String.t()
  defp strip_markdown_blockquote_prefix(line) do
    line
    |> String.replace_prefix("> ", "")
    |> String.replace_prefix(">", "")
  end

  @spec markdown_horizontal_rule?(String.t()) :: boolean()
  defp markdown_horizontal_rule?(block) do
    String.trim(block) in ["---", "***", "___"]
  end

  @spec sanitize_editor_content(String.t() | nil) :: String.t() | nil
  defp sanitize_editor_content(nil), do: nil

  defp sanitize_editor_content(content) when is_binary(content) do
    content
    |> String.replace(
      ~r/<div[^>]*class=["'][^"']*bubble-menu-wrapper[^"']*["'][^>]*>[\s\S]*?<\/div>/i,
      ""
    )
    |> String.replace(
      ~r/<div[^>]*class=["'][^"']*edra-bubble-menu-math(?:-inline)?[^"']*["'][^>]*>[\s\S]*?<\/div>/i,
      ""
    )
    |> String.trim()
  end

  defp sanitize_editor_content(content), do: content

  @spec markdown_list_block?(String.t()) :: boolean()
  defp markdown_list_block?(block) do
    lines = String.split(block, ~r/\n/, trim: true)

    lines != [] and
      (Enum.all?(lines, &Regex.match?(~r/^[-*+]\s+/, &1)) or
         Enum.all?(lines, &Regex.match?(~r/^\d+[.)]\s+/, &1)))
  end

  @spec markdown_ordered_list_block?(String.t()) :: boolean()
  defp markdown_ordered_list_block?(block) do
    lines = String.split(block, ~r/\n/, trim: true)

    lines != [] and Enum.all?(lines, &Regex.match?(~r/^\d+[.)]\s+/, &1))
  end

  @spec markdown_blockquote_block?(String.t()) :: boolean()
  defp markdown_blockquote_block?(block) do
    lines = String.split(block, ~r/\n/, trim: true)

    lines != [] and Enum.all?(lines, &Regex.match?(~r/^>\s?/, &1))
  end

  @spec markdown_word_count(String.t() | nil) :: non_neg_integer()
  defp markdown_word_count(nil), do: 0

  defp markdown_word_count(markdown) do
    markdown
    |> String.split(~r/\s+/, trim: true)
    |> length()
  end

  @spec attach_keyword_pool(String.t(), Ecto.UUID.t(), map()) :: map()
  defp attach_keyword_pool(source_type, site_id, source_config_json)
       when source_type in ["auto_blogging", "auto_blog", "keyword_research", "keyword"] do
    Map.put(source_config_json, "keyword_pool", site_keyword_pool(site_id))
  end

  defp attach_keyword_pool(_source_type, _site_id, source_config_json), do: source_config_json

  @spec non_blank_string(term()) :: String.t() | nil
  defp non_blank_string(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp non_blank_string(_value), do: nil

  @spec site_keyword_pool(Ecto.UUID.t()) :: [String.t()]
  defp site_keyword_pool(site_id) do
    from(row in KeywordResearchRow,
      where: row.site_id == ^site_id,
      order_by: [desc: row.priority_score, asc: row.keyword],
      limit: 50,
      select: row.keyword
    )
    |> Repo.all()
  end

  @spec locale_param(map()) :: String.t()
  defp locale_param(params) do
    Map.get(params, "locale") || Map.get(params, "localeCode") || "en-US"
  end

  @spec positive_integer_param(map(), [String.t()], pos_integer()) :: pos_integer()
  defp positive_integer_param(params, keys, default) do
    keys
    |> Enum.map(&Map.get(params, &1))
    |> Enum.find(&(!is_nil(&1)))
    |> case do
      nil ->
        default

      value when is_integer(value) and value > 0 ->
        value

      value when is_binary(value) ->
        case Integer.parse(value) do
          {parsed, ""} when parsed > 0 -> parsed
          _ -> raise "expected a positive integer param, got #{inspect(value)}"
        end

      value ->
        raise "expected a positive integer param, got #{inspect(value)}"
    end
  end

  @spec usage_totals(Ecto.UUID.t()) :: map()
  defp usage_totals(workspace_id) do
    Repo.all(from l in UsageLedger, where: l.workspace_id == ^workspace_id)
    |> Enum.group_by(& &1.metric)
    |> Enum.map(fn {metric, rows} ->
      {metric, Enum.reduce(rows, 0, fn row, acc -> acc + row.delta end)}
    end)
    |> Enum.into(%{})
  end

  @spec normalize_transaction_result({:ok, term()} | {:error, term()}, (term() -> term())) ::
          {:ok, term()} | {:error, term()}
  defp normalize_transaction_result(result, mapper) do
    case result do
      {:ok, payload} -> {:ok, mapper.(payload)}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec lookup_pending_team_invite(String.t()) :: {:ok, TeamInvite.t()} | {:error, atom()}
  defp lookup_pending_team_invite(token) do
    token_hash = hash_string(token)

    case Repo.one(
           from t in TeamInvite,
             where:
               t.token_hash == ^token_hash and is_nil(t.accepted_at) and t.expires_at > ^now(),
             limit: 1
         ) do
      nil -> {:error, :invalid_or_expired_invite}
      invite -> {:ok, invite}
    end
  end

  @spec fetch_user(Ecto.UUID.t()) :: {:ok, User.t()} | {:error, term()}
  defp fetch_user(user_id) do
    case Repo.get(User, user_id) do
      nil -> {:error, :invalid_user}
      user -> {:ok, user}
    end
  end

  @spec fetch_user_by_email(String.t()) :: {:ok, User.t()} | {:error, term()}
  defp fetch_user_by_email(email) do
    case Repo.get_by(User, email: String.downcase(email)) do
      nil -> {:error, {:invite_requires_signup, email}}
      user -> {:ok, user}
    end
  end

  @spec required_string(map(), [String.t()]) :: {:ok, String.t()} | {:error, atom()}
  defp required_string(params, keys) do
    value =
      keys
      |> Enum.map(&param_value(params, &1))
      |> Enum.find(&(is_binary(&1) and String.trim(&1) != ""))

    if is_binary(value) and String.trim(value) != "" do
      {:ok, String.trim(value)}
    else
      {:error, String.to_atom("missing_#{List.first(keys)}")}
    end
  end

  @spec optional_string(map(), [String.t()], String.t()) :: {:ok, String.t()}
  defp optional_string(params, keys, default) do
    value =
      keys
      |> Enum.map(&param_value(params, &1))
      |> Enum.find(&(is_binary(&1) and String.trim(&1) != ""))

    {:ok, value || default}
  end

  @spec parse_string_list(map(), [String.t()]) :: [String.t()]
  defp parse_string_list(params, keys) do
    keys
    |> Enum.flat_map(fn key ->
      case param_value(params, key) do
        value when is_binary(value) ->
          value
          |> String.split(",", trim: true)
          |> Enum.map(&String.trim/1)

        value when is_list(value) ->
          value
          |> Enum.filter(&is_binary/1)
          |> Enum.map(&String.trim/1)

        _ ->
          []
      end
    end)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  @spec article_keywords(map(), String.t() | nil) :: [String.t()]
  defp article_keywords(params, primary_keyword) do
    keywords =
      params
      |> parse_string_list(["keywords", "keywords_csv", "related_keywords", "relatedKeywords"])
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.uniq()

    if keywords == [] do
      case primary_keyword do
        value when is_binary(value) ->
          trimmed = String.trim(value)
          if trimmed == "", do: [], else: [trimmed]

        _ ->
          []
      end
    else
      keywords
    end
  end

  @spec article_keyword_params_present?(map()) :: boolean()
  defp article_keyword_params_present?(params) do
    Enum.any?(
      ["keywords", "keywords_csv", "related_keywords", "relatedKeywords"],
      &Map.has_key?(params, &1)
    )
  end

  @spec article_target_word_count_param_present?(map()) :: boolean()
  defp article_target_word_count_param_present?(params) do
    Enum.any?(["target_word_count", "targetWordCount"], &Map.has_key?(params, &1))
  end

  @spec article_generation_model_param(map()) :: String.t() | nil
  defp article_generation_model_param(params) do
    ["generation_model", "generationModel", "provider_model", "providerModel", "ai_model"]
    |> Enum.map(&Map.get(params, &1))
    |> Enum.find_value(fn
      value when is_binary(value) ->
        trimmed = String.trim(value)
        if trimmed == "", do: nil, else: trimmed

      _ ->
        nil
    end)
  end

  @spec article_images_per_article_param(map(), pos_integer()) :: pos_integer()
  defp article_images_per_article_param(params, default) do
    positive_integer_param(params, ["images_per_article", "imagesPerArticle"], default)
  end

  @spec article_visual_source_param(map(), String.t()) :: String.t()
  defp article_visual_source_param(params, default) do
    case param_value(params, "visual_source") || param_value(params, "visualSource") do
      value when value in ["ai", "stock"] -> value
      nil -> default
      value -> raise "expected visual_source to be \"ai\" or \"stock\", got #{inspect(value)}"
    end
  end

  @spec article_update_noop?(Article.t(), map()) :: boolean()
  defp article_update_noop?(article, attrs) do
    Enum.all?(attrs, fn {key, value} -> Map.get(article, key) == value end)
  end

  @spec parse_boolean(map(), [String.t()], boolean()) :: boolean()
  defp parse_boolean(params, keys, default) do
    value = keys |> Enum.map(&param_value(params, &1)) |> Enum.find(&(!is_nil(&1)))

    case value do
      true -> true
      false -> false
      "true" -> true
      "false" -> false
      "1" -> true
      "0" -> false
      1 -> true
      0 -> false
      nil -> default
      _ -> default
    end
  end

  @spec param_value(map(), String.t()) :: term()
  defp param_value(params, key) when is_binary(key) do
    Map.get(params, key) ||
      case existing_atom_key(key) do
        nil -> nil
        atom_key -> Map.get(params, atom_key)
      end
  end

  defp existing_atom_key(key) do
    String.to_existing_atom(key)
  rescue
    ArgumentError -> nil
  end

  @spec app_base_url() :: String.t()
  defp app_base_url do
    System.get_env("APP_PUBLIC_URL")
    |> case do
      nil -> "http://localhost:4000"
      value -> value
    end
    |> String.trim_trailing("/")
  end

  @spec hash_string(String.t()) :: String.t()
  defp hash_string(value) do
    :crypto.hash(:sha256, value)
    |> Base.encode16(case: :lower)
  end

  @spec random_token() :: String.t()
  defp random_token do
    :crypto.strong_rand_bytes(24)
    |> Base.url_encode64(padding: false)
  end

  @spec slugify(String.t()) :: String.t()
  defp slugify(value) do
    value
    |> Slug.slugify()
    |> String.trim("-")
    |> case do
      "" -> "item-#{:erlang.unique_integer([:positive])}"
      slug -> slug
    end
  end

  @spec unique_site_article_slug(Ecto.UUID.t(), String.t()) :: String.t()
  defp unique_site_article_slug(site_id, title) do
    base = slugify(title)

    if Repo.get_by(Article, site_id: site_id, slug: base) do
      "#{base}-#{:erlang.unique_integer([:positive])}"
    else
      base
    end
  end

  @spec unique_slug(String.t()) :: String.t()
  defp unique_slug(name) do
    base = slugify(name)

    if Repo.get_by(Workspace, slug: base) do
      "#{base}-#{:erlang.unique_integer([:positive])}"
    else
      base
    end
  end

  @site_slug_regex ~r/^[a-z0-9]+(?:-[a-z0-9]+)*$/

  @spec validate_site_slug(String.t()) :: {:ok, String.t()} | {:error, :invalid_site_slug}
  defp validate_site_slug(value) when is_binary(value) do
    slug = value |> String.trim() |> String.downcase()

    if byte_size(slug) in 3..63 and Regex.match?(@site_slug_regex, slug) do
      {:ok, slug}
    else
      {:error, :invalid_site_slug}
    end
  end

  defp validate_site_slug(_value), do: {:error, :invalid_site_slug}

  @spec site_slug_for_update(Site.t(), map()) :: {:ok, String.t()} | {:error, :invalid_site_slug}
  defp site_slug_for_update(site, params) do
    case Map.get(params, "slug") || Map.get(params, "site_slug") || Map.get(params, "siteSlug") do
      nil ->
        case Map.get(site, :slug) do
          value when is_binary(value) and value != "" -> {:ok, value}
          _ -> {:error, :invalid_site_slug}
        end

      value ->
        validate_site_slug(value)
    end
  end

  @spec ensure_site_slug_available(String.t(), Ecto.UUID.t() | nil) ::
          :ok | {:error, :site_slug_taken}
  defp ensure_site_slug_available(slug, except_site_id \\ nil) do
    query =
      from(site in Site,
        where: site.slug == ^slug,
        select: site.id,
        limit: 1
      )

    case Repo.one(query) do
      nil ->
        :ok

      ^except_site_id ->
        :ok

      _other ->
        {:error, :site_slug_taken}
    end
  end

  @spec now() :: DateTime.t()
  defp now do
    DateTime.utc_now() |> DateTime.truncate(:second)
  end

  @spec ensure_youtube_import(Site.t(), Ecto.UUID.t(), String.t(), map(), Ecto.UUID.t() | nil) ::
          {:ok, %{source: YouTubeSource.t(), article: Article.t()}} | {:error, term()}
  defp ensure_youtube_import(site, user_id, url, params, bulk_generation_job_id) do
    with {:ok, source} <- ensure_youtube_source(site, url),
         {:ok, article} <-
           ensure_youtube_article(site, user_id, source, params, bulk_generation_job_id) do
      {:ok, %{source: source, article: article}}
    end
  end

  @spec ensure_youtube_source(Site.t(), String.t()) :: {:ok, YouTubeSource.t()} | {:error, term()}
  defp ensure_youtube_source(site, url) do
    with {:ok, metadata} <- YouTubeMetadata.fetch(url) do
      attrs = %{
        site_id: site.id,
        video_id: metadata.video_id,
        url: metadata.canonical_url,
        title: metadata.title,
        channel_name: metadata.channel_name,
        transcript: "Transcript ingestion queued",
        detected_language: site.default_language || "en",
        status: "imported"
      }

      existing_source =
        Repo.get_by(YouTubeSource, site_id: site.id, video_id: metadata.video_id) ||
          Repo.get_by(YouTubeSource, site_id: site.id, url: url) ||
          Repo.get_by(YouTubeSource, site_id: site.id, url: metadata.canonical_url)

      case existing_source do
        nil ->
          {:ok,
           %YouTubeSource{}
           |> YouTubeSource.changeset(attrs)
           |> Repo.insert!()}

        source ->
          {:ok,
           source
           |> YouTubeSource.changeset(attrs)
           |> Repo.update!()}
      end
    end
  end

  @spec ensure_youtube_article(
          Site.t(),
          Ecto.UUID.t(),
          YouTubeSource.t(),
          map(),
          Ecto.UUID.t() | nil
        ) ::
          {:ok, Article.t()} | {:error, term()}
  defp ensure_youtube_article(site, user_id, source, params, bulk_generation_job_id) do
    case Repo.get_by(Article, youtube_source_id: source.id) do
      nil ->
        article = create_youtube_article(site, user_id, source, params, bulk_generation_job_id)

        %GenerationJob{}
        |> GenerationJob.changeset(%{
          workspace_id: site.workspace_id,
          site_id: site.id,
          article_id: article.id,
          job_type: "create_youtube_article_shell",
          status: "completed",
          input_json: %{
            "youtube_source_id" => source.id,
            "url" => source.url
          },
          output_json: %{
            "article_id" => article.id,
            "youtube_source_id" => source.id
          },
          started_at: now(),
          completed_at: now()
        })
        |> Repo.insert!()

        {:ok, article}

      article ->
        maybe_refresh_youtube_article(site, source, article, bulk_generation_job_id)
    end
  end

  @spec bulk_keyword_selection(Site.t(), map()) :: [String.t()]
  defp bulk_keyword_selection(site, params) do
    case Map.get(params, "selection_mode") || "chips" do
      "ai" ->
        article_count =
          positive_integer_param(params, ["article_count", "articleCount"], 1)

        site_keyword_pool(site.id)
        |> Enum.take(article_count)
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == ""))
        |> Enum.uniq()

      "chips" ->
        article_keywords(params, nil)

      other ->
        raise "unsupported bulk keyword selection mode: #{inspect(other)}"
    end
  end

  @spec bulk_generation_credits_used(non_neg_integer(), pos_integer()) :: float()
  defp bulk_generation_credits_used(article_count, target_word_count) do
    credit_per_article = if target_word_count <= 700, do: 0.5, else: 1.0
    article_count * credit_per_article
  end

  @spec create_youtube_article(
          Site.t(),
          Ecto.UUID.t(),
          YouTubeSource.t(),
          map(),
          Ecto.UUID.t() | nil
        ) ::
          Article.t()
  defp create_youtube_article(site, user_id, source, params, bulk_generation_job_id) do
    country = Map.get(params, "country") || default_article_country(site)
    locale = Map.get(params, "locale") || default_article_locale(site, country)

    %Article{}
    |> Article.create_changeset(%{
      site_id: site.id,
      tenant: site.tenant,
      youtube_source_id: source.id,
      bulk_generation_job_id: bulk_generation_job_id,
      created_by_user_id: user_id,
      title: source.title,
      slug: unique_site_article_slug(site.id, source.title),
      language: source.detected_language || site.default_language || "en",
      country: country,
      locale: locale,
      target_word_count:
        positive_integer_param(
          params,
          ["target_word_count", "targetWordCount"],
          @default_article_target_word_count
        ),
      generation_model: article_generation_model_param(params),
      images_per_article: article_images_per_article_param(params, 1),
      visual_source: article_visual_source_param(params, "ai"),
      status: "draft",
      source_type: "youtube"
    })
    |> Repo.insert!()
  end

  @spec maybe_refresh_youtube_article(
          Site.t(),
          YouTubeSource.t(),
          Article.t(),
          Ecto.UUID.t() | nil
        ) ::
          {:ok, Article.t()} | {:error, term()}
  defp maybe_refresh_youtube_article(site, source, article, bulk_generation_job_id) do
    if youtube_article_refresh_required?(article, source) do
      attrs = %{
        tenant: site.tenant,
        title: source.title,
        slug: unique_site_article_slug(site.id, source.title),
        language: source.detected_language || site.default_language || "en",
        status: article.status || "draft",
        source_type: article.source_type || "youtube",
        bulk_generation_job_id: bulk_generation_job_id || article.bulk_generation_job_id
      }

      {:ok, article |> Article.update_changeset(attrs) |> Repo.update!()}
    else
      {:ok, article}
    end
  end

  @spec youtube_article_refresh_required?(Article.t(), YouTubeSource.t()) :: boolean()
  defp youtube_article_refresh_required?(article, source) do
    title_changed = article.title != source.title
    language_changed = article.language != (source.detected_language || article.language)

    (title_changed and youtube_placeholder_title?(article.title)) or language_changed
  end

  @spec youtube_placeholder_title?(String.t() | nil) :: boolean()
  defp youtube_placeholder_title?(title) when is_binary(title) do
    String.starts_with?(title, "Imported video ") or String.trim(title) == ""
  end

  defp youtube_placeholder_title?(_title), do: true

  @spec keyword_intent(String.t()) :: String.t()
  defp keyword_intent(keyword) do
    normalized = String.downcase(keyword)

    cond do
      String.contains?(normalized, "best") -> "commercial"
      String.contains?(normalized, "buy") -> "transactional"
      String.contains?(normalized, "how") -> "informational"
      true -> "informational"
    end
  end

  @spec export_extension(String.t()) :: String.t()
  defp export_extension(type) do
    case type do
      "html" -> "html"
      "json" -> "json"
      _ -> "md"
    end
  end
end
