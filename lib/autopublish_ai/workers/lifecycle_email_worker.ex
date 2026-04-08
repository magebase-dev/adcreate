defmodule AutopublishAi.Workers.LifecycleEmailWorker do
  @moduledoc """
  Daily Oban worker that evaluates lifecycle email triggers and enqueues
  `EmailDispatchWorker` jobs for users who qualify.

  Three rules are evaluated on every run:

  1. **SEO playbook** — day 3 after sign-up, for users who opted in to marketing
     emails.  Each user receives this email at most once (deduplicated via the
     `email_deliveries` table).

  2. **Plan upgrade offer** — day 7 after sign-up, for free-plan workspace owners
     who opted in.  Also sent at most once per user.

  3. **Trial ending reminder** — sent when a subscription's `trial_ends_at` is
     within the next 3 days.  Also sent at most once per user.

  The worker is expected to be scheduled daily at 09:00 UTC via
  `Oban.Plugins.Cron`; see `config/config.exs`.
  """

  use Oban.Worker, queue: :default, max_attempts: 1

  import Ecto.Query

  require Logger

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.EmailDelivery
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Workers.EmailDispatchWorker

  # How many days after sign-up each lifecycle email fires.
  @seo_playbook_day 3
  @upgrade_offer_day 7
  # How many days before trial end to send the warning.
  @trial_ending_days_before 3

  # ±1 h window around the target day so minute-level cron jitter doesn't skip
  # users whose account was created just before/after the 24-hour boundary.
  @window_seconds 3_600

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok
  def perform(%Oban.Job{}) do
    enqueue_seo_playbook_emails()
    enqueue_upgrade_offer_emails()
    enqueue_trial_ending_emails()
    :ok
  end

  # ── Private helpers ────────────────────────────────────────────────────────

  @spec enqueue_seo_playbook_emails() :: :ok
  defp enqueue_seo_playbook_emails do
    window_start =
      DateTime.add(DateTime.utc_now(), -@seo_playbook_day * 86_400 - @window_seconds, :second)

    window_end =
      DateTime.add(DateTime.utc_now(), -@seo_playbook_day * 86_400 + @window_seconds, :second)

    from(u in User,
      join: wm in WorkspaceMembership,
      on: wm.user_id == u.id and wm.role == "owner",
      join: w in Workspace,
      on: w.id == wm.workspace_id,
      where:
        u.marketing_opt_in == true and
          u.inserted_at >= ^window_start and
          u.inserted_at <= ^window_end,
      distinct: u.id,
      select: {u.id, w.id}
    )
    |> Repo.all()
    |> Enum.reject(fn {user_id, _workspace_id} -> already_sent?(user_id, "seo_playbook") end)
    |> Enum.each(fn {user_id, workspace_id} ->
      %{
        "template_key" => "seo_playbook",
        "user_id" => user_id,
        "workspace_id" => workspace_id,
        "params" => %{}
      }
      |> EmailDispatchWorker.new()
      |> Oban.insert()

      Logger.info("[LifecycleEmailWorker] enqueued seo_playbook",
        user_id: user_id,
        workspace_id: workspace_id
      )
    end)
  end

  @spec enqueue_upgrade_offer_emails() :: :ok
  defp enqueue_upgrade_offer_emails do
    window_start =
      DateTime.add(DateTime.utc_now(), -@upgrade_offer_day * 86_400 - @window_seconds, :second)

    window_end =
      DateTime.add(DateTime.utc_now(), -@upgrade_offer_day * 86_400 + @window_seconds, :second)

    from(u in User,
      join: wm in WorkspaceMembership,
      on: wm.user_id == u.id and wm.role == "owner",
      join: w in Workspace,
      on: w.id == wm.workspace_id,
      join: sub in Subscription,
      on: sub.workspace_id == w.id,
      where:
        u.marketing_opt_in == true and
          u.inserted_at >= ^window_start and
          u.inserted_at <= ^window_end and
          sub.plan_key == "free",
      distinct: u.id,
      select: {u.id, w.id}
    )
    |> Repo.all()
    |> Enum.reject(fn {user_id, _workspace_id} ->
      already_sent?(user_id, "plan_upgrade_offer")
    end)
    |> Enum.each(fn {user_id, workspace_id} ->
      %{
        "template_key" => "plan_upgrade_offer",
        "user_id" => user_id,
        "workspace_id" => workspace_id,
        "params" => %{}
      }
      |> EmailDispatchWorker.new()
      |> Oban.insert()

      Logger.info("[LifecycleEmailWorker] enqueued plan_upgrade_offer",
        user_id: user_id,
        workspace_id: workspace_id
      )
    end)
  end

  @spec enqueue_trial_ending_emails() :: :ok
  defp enqueue_trial_ending_emails do
    now = DateTime.utc_now()
    cutoff = DateTime.add(now, @trial_ending_days_before * 86_400, :second)

    from(sub in Subscription,
      join: w in Workspace,
      on: w.id == sub.workspace_id,
      join: u in User,
      on: u.id == w.owner_user_id,
      where:
        sub.status == "active" and
          not is_nil(sub.trial_ends_at) and
          sub.trial_ends_at > ^now and
          sub.trial_ends_at <= ^cutoff,
      select: {u.id, w.id, sub.plan_key, sub.billing_interval, sub.trial_ends_at}
    )
    |> Repo.all()
    |> Enum.reject(fn {user_id, _w, _plan, _interval, _trial} ->
      already_sent?(user_id, "trial_ending")
    end)
    |> Enum.each(fn {user_id, workspace_id, plan_key, billing_interval, trial_ends_at} ->
      %{
        "template_key" => "trial_ending",
        "user_id" => user_id,
        "workspace_id" => workspace_id,
        "params" => %{
          "plan_key" => plan_key,
          "billing_interval" => billing_interval,
          "trial_ends_at" => DateTime.to_iso8601(trial_ends_at),
          "workspace_id" => workspace_id
        }
      }
      |> EmailDispatchWorker.new()
      |> Oban.insert()

      Logger.info("[LifecycleEmailWorker] enqueued trial_ending",
        user_id: user_id,
        workspace_id: workspace_id
      )
    end)
  end

  @spec already_sent?(Ecto.UUID.t(), String.t()) :: boolean()
  defp already_sent?(user_id, template_key) do
    Repo.exists?(
      from(ed in EmailDelivery,
        where: ed.user_id == ^user_id and ed.template_key == ^template_key
      )
    )
  end
end
