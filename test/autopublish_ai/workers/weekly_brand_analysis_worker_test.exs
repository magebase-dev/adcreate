defmodule AutopublishAi.Workers.WeeklyBrandAnalysisWorkerTest do
  use AutopublishAi.DataCase, async: false

  import Ecto.Query

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.VisibilityCitation
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.VisibilityScan
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo
  alias AutopublishAi.Workers.WeeklyBrandAnalysisWorker

  test "perform/1 refreshes every site and the cron runs weekly on Monday morning" do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    Repo.update_all(
      from(site in Site, where: not is_nil(site.onboarding_status)),
      set: [onboarding_status: "pending", onboarding_completed_at: nil]
    )

    user =
      %User{}
      |> User.create_changeset(%{
        email: "weekly-brand-analysis-#{suffix}@example.com",
        name: "Weekly Brand Analysis #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Weekly Brand Analysis Workspace #{suffix}",
        slug: "weekly-brand-analysis-workspace-#{suffix}",
        tenant: "weekly-brand-analysis-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site_ids =
      for index <- 1..2 do
        site =
          %Site{}
          |> Site.create_changeset(%{
            workspace_id: workspace.id,
            tenant: workspace.tenant,
            name: "Weekly Brand Analysis Site #{suffix}-#{index}",
            primary_domain: "weekly-brand-analysis-#{suffix}-#{index}.example.com",
            cms_type: "managed",
            default_language: "en",
            region: "us",
            status: "active",
            onboarding_status: "completed",
            onboarding_completed_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
          })
          |> Repo.insert!()

        %SiteBrandDocument{}
        |> SiteBrandDocument.changeset(%{
          site_id: site.id,
          source_url: "https://#{site.primary_domain}",
          page_title: "Weekly Brand Analysis Site #{suffix}-#{index}",
          content_markdown: "# Weekly Brand Analysis Site #{suffix}-#{index}\n\nSource content.",
          content_text: "Source content.",
          status: "embedded",
          chunk_count: 1,
          scraped_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
        })
        |> Repo.insert!()

        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: workspace.tenant,
          title: "Site #{index} analysis source",
          slug: "site-#{index}-analysis-source",
          language: "en",
          country: "US",
          locale: "en-US",
          status: "draft",
          source_type: "keyword",
          keywords: ["weekly", "analysis"]
        })
        |> Repo.insert!()

        site.id
      end

    assert :ok = WeeklyBrandAnalysisWorker.perform(%Oban.Job{})

    assert Repo.aggregate(
             from(job in GenerationJob,
               where:
                 job.workspace_id == ^workspace.id and job.job_type == "brand_analysis" and
                   job.status == "completed"
             ),
             :count
           ) == 2

    assert Repo.aggregate(
             from(scan in VisibilityScan,
               join: project in VisibilityProject,
               on: project.id == scan.visibility_project_id,
               where: project.site_id in ^site_ids and scan.status == "completed"
             ),
             :count
           ) == 2

    assert Repo.aggregate(
             from(citation in VisibilityCitation,
               join: scan in VisibilityScan,
               on: scan.id == citation.visibility_scan_id,
               join: project in VisibilityProject,
               on: project.id == scan.visibility_project_id,
               where: project.site_id in ^site_ids
             ),
             :count
           ) == 6

    assert Enum.all?(site_ids, fn site_id ->
             Repo.exists?(
               from(job in GenerationJob,
                 where:
                   job.workspace_id == ^workspace.id and job.site_id == ^site_id and
                     job.job_type == "brand_analysis"
               )
             )
           end)

    oban_config = Application.fetch_env!(:autopublish_ai, Oban)

    {Oban.Plugins.Cron, plugin_opts} =
      Enum.find(oban_config[:plugins], fn
        {Oban.Plugins.Cron, _} -> true
        _ -> false
      end)

    assert {"0 9 * * 1", WeeklyBrandAnalysisWorker} in Keyword.fetch!(plugin_opts, :crontab)
  end
end
