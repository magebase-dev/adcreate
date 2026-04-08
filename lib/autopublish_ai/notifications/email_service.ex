defmodule AutopublishAi.Notifications.EmailService do
  @moduledoc "Transactional and marketing email delivery through Brevo with Svelte templates."

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.EmailDelivery
  alias AutopublishAi.Mailer
  alias AutopublishAi.Notifications.Brevo

  @transactional_templates [
    "password_reset",
    "email_confirmation",
    "team_invitation",
    "welcome",
    "publish_success",
    "billing_receipt",
    "trial_ending"
  ]

  @marketing_templates [
    "weekly_digest",
    "feature_announcement",
    "seo_playbook",
    "plan_upgrade_offer"
  ]

  @spec all_templates() :: [String.t()]
  def all_templates do
    @transactional_templates ++ @marketing_templates
  end

  @spec send_password_reset(map(), String.t()) :: {:ok, map()} | {:error, term()}
  def send_password_reset(user, reset_token) do
    send_campaign(
      "password_reset",
      :transactional,
      user,
      %{
        "reset_url" => reset_url(reset_token),
        "expires_in_minutes" => 60,
        "user_name" => user.name
      },
      nil
    )
  end

  @spec send_email_confirmation(map(), map(), String.t()) :: {:ok, map()} | {:error, term()}
  def send_email_confirmation(user, workspace, confirmation_token) do
    send_campaign(
      "email_confirmation",
      :transactional,
      user,
      %{
        "confirm_url" => confirmation_url(confirmation_token),
        "user_name" => user.name,
        "workspace_name" => workspace.name
      },
      workspace.id
    )
  end

  @spec send_team_invitation(map(), map(), map(), map(), String.t()) ::
          {:ok, map()} | {:error, term()}
  def send_team_invitation(recipient, workspace, inviter, invite, invite_token) do
    send_campaign(
      "team_invitation",
      :transactional,
      recipient,
      %{
        "accept_url" => invitation_url(invite_token),
        "invitee_email" => recipient.email,
        "inviter_name" => inviter.name,
        "role" => invite.role,
        "workspace_name" => workspace.name
      },
      workspace.id
    )
  end

  @spec send_welcome(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_welcome(user, workspace) do
    send_campaign(
      "welcome",
      :transactional,
      user,
      %{
        "user_name" => user.name,
        "workspace_name" => workspace.name,
        "dashboard_url" => app_dashboard_url()
      },
      workspace.id
    )
  end

  @spec send_marketing_welcome(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_marketing_welcome(user, workspace) do
    send_campaign(
      "feature_announcement",
      :marketing,
      user,
      %{
        "user_name" => user.name,
        "workspace_name" => workspace.name,
        "value_prop" => "research -> brief -> draft -> optimize -> review -> publish"
      },
      workspace.id
    )
  end

  @spec send_publish_success(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_publish_success(user, article) do
    send_campaign(
      "publish_success",
      :transactional,
      user,
      %{
        "article_title" => article.title,
        "article_slug" => article.slug,
        "published_url" => article.external_url || ""
      },
      nil
    )
  end

  @spec send_billing_receipt(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_billing_receipt(user, subscription) do
    send_campaign(
      "billing_receipt",
      :transactional,
      user,
      %{
        "plan_key" => subscription.plan_key,
        "billing_interval" => subscription.billing_interval,
        "portal_url" => "#{app_base_url()}/dashboard/billing"
      },
      subscription.workspace_id
    )
  end

  @spec send_trial_ending(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_trial_ending(user, subscription) do
    days_left =
      case subscription.trial_ends_at do
        nil ->
          3

        trial_ends_at ->
          diff = DateTime.diff(trial_ends_at, DateTime.utc_now(), :second)
          max(ceil(diff / 86_400), 1)
      end

    send_campaign(
      "trial_ending",
      :transactional,
      user,
      %{
        "days_left" => days_left,
        "upgrade_url" => "#{app_base_url()}/dashboard/billing",
        "user_name" => user.name
      },
      subscription.workspace_id
    )
  end

  @spec send_seo_playbook(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_seo_playbook(user, workspace) do
    send_campaign(
      "seo_playbook",
      :marketing,
      user,
      %{
        "user_name" => user.name,
        "dashboard_url" => "#{app_base_url()}/dashboard/ai-visibility",
        "workspace_name" => workspace.name
      },
      workspace.id
    )
  end

  @spec send_upgrade_offer(map(), map()) :: {:ok, map()} | {:error, term()}
  def send_upgrade_offer(user, workspace) do
    send_campaign(
      "plan_upgrade_offer",
      :marketing,
      user,
      %{
        "user_name" => user.name,
        "upgrade_url" => "#{app_base_url()}/dashboard/billing",
        "workspace_name" => workspace.name
      },
      workspace.id
    )
  end

  @spec send_weekly_digest(map(), map(), map()) :: {:ok, map()} | {:error, term()}
  def send_weekly_digest(user, workspace, stats) do
    send_campaign(
      "weekly_digest",
      :marketing,
      user,
      %{
        "user_name" => user.name,
        "workspace_name" => workspace.name,
        "articles_published" => Map.get(stats, :articles_published, 0),
        "total_clicks" => Map.get(stats, :total_clicks, 0),
        "dashboard_url" => app_dashboard_url()
      },
      workspace.id
    )
  end

  @spec send_campaign(String.t(), atom(), map(), map(), Ecto.UUID.t() | nil) ::
          {:ok, map()} | {:error, term()}
  def send_campaign(template_key, campaign_type, user, params, workspace_id) do
    if template_key not in all_templates() do
      {:error, :unsupported_template}
    else
      do_send_campaign(template_key, campaign_type, user, params, workspace_id)
    end
  end

  @spec do_send_campaign(String.t(), atom(), map(), map(), Ecto.UUID.t() | nil) ::
          {:ok, map()} | {:error, term()}
  defp do_send_campaign(template_key, campaign_type, user, params, workspace_id) do
    result =
      case mail_delivery_backend() do
        :local ->
          html_content = render_svelte_template!(template_key, params)
          recipient_name = confirmation_recipient_name(template_key, user.name)

          email =
            Swoosh.Email.new()
            |> Swoosh.Email.from({"AutoPublish AI", local_sender_email()})
            |> Swoosh.Email.to({recipient_name, user.email})
            |> Swoosh.Email.subject(subject_for(template_key))
            |> Swoosh.Email.html_body(html_content)

          case Mailer.deliver(email) do
            {:ok, %{id: provider_message_id}} ->
              %{provider: "local", provider_message_id: provider_message_id}

            {:error, reason} ->
              {:error, reason}
          end

        :brevo ->
          case template_id(template_key) do
            nil ->
              html_content = render_svelte_template!(template_key, params)

              Brevo.send_html_email!(%{
                to_email: user.email,
                to_name: user.name,
                subject: subject_for(template_key),
                html_content: html_content,
                tags: ["autopublishai", Atom.to_string(campaign_type), template_key]
              })

            template_id ->
              Brevo.send_template_email!(%{
                to_email: user.email,
                to_name: user.name,
                template_id: template_id,
                params: params,
                tags: ["autopublishai", Atom.to_string(campaign_type), template_key]
              })
          end
      end

    delivery =
      %EmailDelivery{}
      |> EmailDelivery.changeset(%{
        workspace_id: workspace_id,
        user_id: user.id,
        campaign_type: Atom.to_string(campaign_type),
        template_key: template_key,
        provider: result.provider,
        provider_message_id: result.provider_message_id,
        status: "queued",
        payload_json: params
      })
      |> Repo.insert()

    case delivery do
      {:ok, record} ->
        {:ok, %{delivery_id: record.id, provider_message_id: result.provider_message_id}}

      {:error, reason} ->
        {:error, reason}
    end
  rescue
    error -> {:error, error}
  end

  @spec confirmation_recipient_name(String.t(), String.t()) :: String.t()
  defp confirmation_recipient_name("email_confirmation", _user_name), do: ""

  defp confirmation_recipient_name("team_invitation", _user_name), do: ""

  defp confirmation_recipient_name(_template_key, user_name), do: user_name

  @spec template_id(String.t()) :: integer() | nil
  defp template_id(template_key) do
    env_key = "BREVO_TEMPLATE_#{String.upcase(template_key)}"

    case System.get_env(env_key) do
      nil ->
        nil

      value ->
        case Integer.parse(value) do
          {template_id, ""} -> template_id
          _ -> raise "#{env_key} must be an integer"
        end
    end
  end

  @spec render_svelte_template!(String.t(), map()) :: String.t()
  defp render_svelte_template!(template_key, params) do
    script = Path.join([File.cwd!(), "scripts", "emails", "render-svelte-email.cjs"])

    {html, 0} =
      System.cmd("node", [script, template_key, Jason.encode!(params)], stderr_to_stdout: true)

    html
  end

  @spec subject_for(String.t()) :: String.t()
  defp subject_for(template_key) do
    case template_key do
      "password_reset" -> "Reset your AutoPublish AI password"
      "email_confirmation" -> "Confirm your AutoPublish AI account"
      "team_invitation" -> "You are invited to join AutoPublish AI"
      "welcome" -> "Welcome to AutoPublish AI"
      "publish_success" -> "Your article is now live"
      "billing_receipt" -> "Your AutoPublish AI billing receipt"
      "trial_ending" -> "Your trial is ending soon"
      "weekly_digest" -> "Your weekly SEO + publishing digest"
      "feature_announcement" -> "New publishing automation features"
      "seo_playbook" -> "Your AI-search visibility playbook"
      "plan_upgrade_offer" -> "Unlock managed themes and higher quotas"
      _ -> "AutoPublish AI update"
    end
  end

  @spec reset_url(String.t()) :: String.t()
  defp reset_url(reset_token) do
    "#{app_base_url()}/auth/reset-password?token=#{reset_token}"
  end

  @spec app_dashboard_url() :: String.t()
  defp app_dashboard_url do
    "#{app_base_url()}/dashboard"
  end

  @spec app_base_url() :: String.t()
  defp app_base_url do
    origin = System.get_env("APP_PUBLIC_URL") || "http://localhost:4000"
    String.trim_trailing(origin, "/")
  end

  @spec confirmation_url(String.t()) :: String.t()
  defp confirmation_url(token) do
    "#{app_base_url()}/auth/confirm-email?token=#{token}"
  end

  @spec invitation_url(String.t()) :: String.t()
  defp invitation_url(token) do
    "#{app_base_url()}/auth/team-invites/#{token}"
  end

  @spec mail_delivery_backend() :: :local | :brevo
  defp mail_delivery_backend do
    case Application.get_env(:autopublish_ai, AutopublishAi.Mailer, [])
         |> Keyword.get(:adapter) do
      Swoosh.Adapters.Local -> :local
      _ -> :brevo
    end
  end

  @spec local_sender_email() :: String.t()
  defp local_sender_email do
    System.get_env("LOCAL_MAILER_FROM_EMAIL") || "no-reply@autopublishai.local"
  end
end
