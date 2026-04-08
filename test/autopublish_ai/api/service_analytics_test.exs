defmodule AutopublishAi.Api.ServiceAnalyticsTest do
  use AutopublishAi.DataCase, async: true

  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.AnalyticsSnapshot
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service

  test "analytics_summary ignores malformed Search Console property ids" do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "analytics-#{suffix}@example.com",
        name: "Analytics #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Analytics Workspace #{suffix}",
        slug: "analytics-workspace-#{suffix}",
        tenant: "analytics-workspace-#{suffix}",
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
        name: "Analytics Site #{suffix}",
        slug: "analytics-site-#{suffix}",
        primary_domain: "analytics-#{suffix}.example.com",
        default_language: "en",
        region: "us",
        cms_type: "managed",
        status: "active"
      })
      |> Repo.insert!()

    property =
      %AnalyticsProperty{}
      |> AnalyticsProperty.changeset(%{
        site_id: site.id,
        provider: "gsc",
        property_id: "sc-domain:https://#{site.primary_domain}",
        display_name: site.primary_domain,
        connected_at: DateTime.utc_now() |> DateTime.truncate(:second),
        status: "connected"
      })
      |> Repo.insert!()

    %AnalyticsSnapshot{}
    |> AnalyticsSnapshot.changeset(%{
      analytics_property_id: property.id,
      date: Date.utc_today(),
      clicks: 323,
      impressions: 9_272,
      ctr: 0.12,
      average_position: 19.3,
      top_pages_json: %{
        "items" => [%{"url" => "https://#{site.primary_domain}/blog/demo", "clicks" => 120}]
      },
      top_queries_json: %{"items" => [%{"query" => "ai blogging", "clicks" => 82}]}
    })
    |> Repo.insert!()

    assert {:ok, summary} = Service.analytics_summary(%{workspace_id: workspace.id}, site.id, %{})

    assert summary == %{
             kpis: %{clicks: 0, impressions: 0, ctr: 0.0, average_position: 0.0},
             series: [],
             top_pages: %{"items" => []},
             top_queries: %{"items" => []}
           }
  end
end
