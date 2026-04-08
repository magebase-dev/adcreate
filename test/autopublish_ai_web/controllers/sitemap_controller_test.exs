defmodule AutopublishAiWeb.SitemapControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Repo

  test "GET /sitemap.xml returns XML with public routes and published articles", %{conn: conn} do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "sitemap-#{suffix}@example.com",
        name: "Sitemap Owner #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Sitemap Workspace #{suffix}",
        slug: "sitemap-workspace-#{suffix}",
        tenant: "sitemap-workspace-#{suffix}",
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
        name: "Sitemap Site #{suffix}",
        primary_domain: "sitemap-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: "Sitemap Published Post",
        slug: "sitemap-published-post",
        status: "published",
        source_type: "keyword",
        content_markdown: "Published content",
        language: "en",
        published_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
      |> Repo.insert!()

    conn = get(conn, "/sitemap.xml")

    assert response = response(conn, 200)
    assert get_resp_header(conn, "content-type") |> List.first() =~ "application/xml"
    assert response =~ ~s(<?xml version="1.0" encoding="UTF-8"?>)
    assert response =~ "http://localhost:4002/pricing"
    assert response =~ "http://localhost:4002/blog/#{article.slug}"
    assert response =~ "<priority>1.0</priority>"
    assert response =~ "<priority>0.6</priority>"
    assert response =~ "<lastmod>"
    assert get_resp_header(conn, "cache-control") |> List.first() =~ "s-maxage=900"
    assert get_resp_header(conn, "surrogate-key") |> List.first() =~ "sitemap"
    assert get_resp_header(conn, "x-autopublish-cache-scope") |> List.first() == "public:sitemap"
  end
end
