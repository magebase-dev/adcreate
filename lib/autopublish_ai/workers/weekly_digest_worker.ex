defmodule AutopublishAi.Workers.WeeklyDigestWorker do
  @moduledoc """
  Weekly Oban worker that sends a publishing + SEO summary digest to every
  workspace owner who has marketing emails enabled and published at least one
  article in the past 7 days.

  Stats included per digest:
  - Articles published in the last 7 days.
  - Total GSC clicks recorded in the last 7 days (across all site analytics
    properties for the workspace).

  Scheduled every Monday at 09:00 UTC via `Oban.Plugins.Cron`; see
  `config/config.exs`.
  """

  use Oban.Worker, queue: :default, max_attempts: 1

  import Ecto.Query

  require Logger

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.AnalyticsSnapshot
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Workers.EmailDispatchWorker

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok
  def perform(%Oban.Job{}) do
    send_weekly_digests()
    :ok
  end

  # ── Private helpers ─────────────────────────────────────────────────────────

  @spec send_weekly_digests() :: :ok
  defp send_weekly_digests do
    week_ago = DateTime.add(DateTime.utc_now(), -7 * 86_400, :second)

    # Workspace owners with marketing opt-in who published at least one article
    # in the last 7 days.
    eligible =
      from(u in User,
        join: wm in WorkspaceMembership,
        on: wm.user_id == u.id and wm.role == "owner",
        join: w in Workspace,
        on: w.id == wm.workspace_id,
        join: s in Site,
        on: s.workspace_id == w.id,
        join: a in Article,
        on:
          a.site_id == s.id and a.status == "published" and
            not is_nil(a.published_at) and
            a.published_at >= ^week_ago,
        where: u.marketing_opt_in == true,
        distinct: [u.id, w.id],
        select: {u.id, w.id}
      )
      |> Repo.all()

    Enum.each(eligible, fn {user_id, workspace_id} ->
      stats = weekly_stats(workspace_id, week_ago)

      %{
        "template_key" => "weekly_digest",
        "user_id" => user_id,
        "workspace_id" => workspace_id,
        "params" => %{
          "articles_published" => stats.articles_published,
          "total_clicks" => stats.total_clicks
        }
      }
      |> EmailDispatchWorker.new()
      |> Oban.insert()

      Logger.info("[WeeklyDigestWorker] enqueued weekly_digest",
        user_id: user_id,
        workspace_id: workspace_id
      )
    end)
  end

  @spec weekly_stats(Ecto.UUID.t(), DateTime.t()) :: %{
          articles_published: non_neg_integer(),
          total_clicks: non_neg_integer()
        }
  defp weekly_stats(workspace_id, since) do
    articles_published =
      Repo.one(
        from(a in Article,
          join: s in Site,
          on: s.id == a.site_id,
          where:
            s.workspace_id == ^workspace_id and a.status == "published" and
              not is_nil(a.published_at) and
              a.published_at >= ^since,
          select: count(a.id)
        )
      ) || 0

    since_date = DateTime.to_date(since)

    total_clicks =
      Repo.one(
        from(snap in AnalyticsSnapshot,
          join: prop in AnalyticsProperty,
          on: prop.id == snap.analytics_property_id,
          join: s in Site,
          on: s.id == prop.site_id,
          where: s.workspace_id == ^workspace_id and snap.date >= ^since_date,
          select: sum(snap.clicks)
        )
      ) || 0

    %{articles_published: articles_published, total_clicks: total_clicks}
  end
end
