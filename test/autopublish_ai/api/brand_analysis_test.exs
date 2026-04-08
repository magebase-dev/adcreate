defmodule AutopublishAi.Api.BrandAnalysisTest do
  use AutopublishAi.DataCase, async: false

  import Ecto.Query

  alias AutopublishAi.Api.BrandAnalysis
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  test "refresh_site!/2 persists a completed analysis run for the site" do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "brand-analysis-#{suffix}@example.com",
        name: "Brand Analysis #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Brand Analysis Workspace #{suffix}",
        slug: "brand-analysis-workspace-#{suffix}",
        tenant: "brand-analysis-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Brand Analysis Site #{suffix}",
        primary_domain: "brand-analysis-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    %SiteBrandDocument{}
    |> SiteBrandDocument.changeset(%{
      site_id: site.id,
      source_url: "https://#{site.primary_domain}",
      page_title: "#{site.name} Home",
      content_markdown: "# #{site.name}\n\nBrand analysis source content.",
      content_text: "Brand analysis source content.",
      status: "embedded",
      chunk_count: 1,
      scraped_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
    })
    |> Repo.insert!()

    for {title, keywords} <- [
          {"Brand Voice Guide", ["brand voice", "strategy"]},
          {"Editorial Systems", ["strategy", "systems"]}
        ] do
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: title,
        slug: String.downcase(String.replace(title, " ", "-")),
        language: "en",
        country: "US",
        locale: "en-US",
        status: "draft",
        source_type: "keyword",
        keywords: keywords
      })
      |> Repo.insert!()
    end

    analysis = BrandAnalysis.refresh_site!(workspace.id, site.id)

    assert analysis["site_name"] == site.name
    assert analysis["primary_domain"] == site.primary_domain
    assert analysis["article_count"] == 2
    assert analysis["recent_titles"] == ["Editorial Systems", "Brand Voice Guide"]

    assert analysis["top_keywords"] == [
             %{"keyword" => "strategy", "count" => 2},
             %{"keyword" => "brand voice", "count" => 1},
             %{"keyword" => "systems", "count" => 1}
           ]

    assert analysis["summary"] ==
             "Analyzed 2 article(s) for site voice and content direction."

    assert Repo.aggregate(
             from(job in GenerationJob,
               where:
                 job.workspace_id == ^workspace.id and job.site_id == ^site.id and
                   job.job_type == "brand_analysis" and job.status == "completed"
             ),
             :count
           ) == 1
  end
end
