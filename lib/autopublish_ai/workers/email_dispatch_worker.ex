defmodule AutopublishAi.Workers.EmailDispatchWorker do
  @moduledoc """
  Oban worker that delivers a single email by dispatching to the appropriate
  `EmailService` function.  The job args must include:

    * `"template_key"` — one of the supported email templates.
    * `"user_id"` — UUID of the recipient user.
    * `"workspace_id"` — UUID of the workspace (optional for transactional emails).
    * `"params"` — map of template-specific context values.

  If the delivery itself fails (bad API key, Brevo error) the job is retried up
  to `max_attempts` times with Oban's built-in backoff.
  """

  use Oban.Worker, queue: :default, max_attempts: 3

  require Logger

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Notifications.EmailService

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, String.t()}
  def perform(%Oban.Job{
        args: %{"template_key" => template_key, "user_id" => user_id} = args
      }) do
    user = Repo.get!(User, user_id)
    workspace_id = args["workspace_id"]
    workspace = workspace_id && Repo.get(Workspace, workspace_id)
    extra = args["params"] || %{}

    case dispatch(template_key, user, workspace, extra) do
      {:ok, _} ->
        :ok

      {:error, reason} ->
        Logger.warning("[EmailDispatchWorker] delivery failed",
          template_key: template_key,
          user_id: user_id,
          reason: inspect(reason)
        )

        {:error, inspect(reason)}
    end
  end

  @spec dispatch(String.t(), User.t(), Workspace.t() | nil, map()) ::
          {:ok, map()} | {:error, term()}
  defp dispatch("publish_success", user, _workspace, extra) do
    article = %{
      title: extra["article_title"] || "",
      slug: extra["article_slug"] || "",
      external_url: extra["published_url"] || ""
    }

    EmailService.send_publish_success(user, article)
  end

  defp dispatch("billing_receipt", user, _workspace, extra) do
    subscription = %{
      plan_key: extra["plan_key"] || "free",
      billing_interval: extra["billing_interval"] || "monthly",
      workspace_id: extra["workspace_id"]
    }

    EmailService.send_billing_receipt(user, subscription)
  end

  defp dispatch("trial_ending", user, _workspace, extra) do
    trial_ends_at =
      case extra["trial_ends_at"] do
        nil ->
          nil

        iso ->
          case DateTime.from_iso8601(iso) do
            {:ok, dt, _offset} -> dt
            _ -> nil
          end
      end

    subscription = %{
      trial_ends_at: trial_ends_at,
      workspace_id: extra["workspace_id"]
    }

    EmailService.send_trial_ending(user, subscription)
  end

  defp dispatch("seo_playbook", user, workspace, _extra) do
    EmailService.send_seo_playbook(user, workspace)
  end

  defp dispatch("plan_upgrade_offer", user, workspace, _extra) do
    EmailService.send_upgrade_offer(user, workspace)
  end

  defp dispatch("weekly_digest", user, workspace, extra) do
    stats = %{
      articles_published: extra["articles_published"] || 0,
      total_clicks: extra["total_clicks"] || 0
    }

    EmailService.send_weekly_digest(user, workspace, stats)
  end

  defp dispatch(template_key, _user, _workspace, _extra) do
    {:error, {:unsupported_template, template_key}}
  end
end
