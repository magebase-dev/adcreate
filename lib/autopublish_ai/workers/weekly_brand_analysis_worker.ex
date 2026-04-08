defmodule AutopublishAi.Workers.WeeklyBrandAnalysisWorker do
  @moduledoc """
  Weekly Oban worker that refreshes brand analysis and AI visibility for every site.

  Scheduled every Monday at 09:00 UTC via `Oban.Plugins.Cron`; see
  `config/config.exs`.
  """

  use Oban.Worker, queue: :default, max_attempts: 1

  alias AutopublishAi.Api.SiteScans

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok
  def perform(%Oban.Job{}) do
    SiteScans.refresh_all_sites!()
    :ok
  end
end
