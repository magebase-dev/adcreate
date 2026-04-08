defmodule AutopublishAiWeb.Api.BackendControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Repo

  @spec unique_email() :: String.t()
  defp unique_email do
    "user-#{System.unique_integer([:positive])}@example.com"
  end

  @spec create_confirmed_user() :: %{email: String.t(), password: String.t()}
  defp create_confirmed_user do
    password = "super-secret-password"

    {:ok, %{user: user, confirmation_token: confirmation_token}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "API Tester"
      })

    {:ok, %{success: true}} = Service.confirm_email(%{"token" => confirmation_token})

    %{email: user.email, password: password}
  end

  @spec sign_in_user(Plug.Conn.t(), %{email: String.t(), password: String.t()}) :: Plug.Conn.t()
  defp sign_in_user(conn, %{email: email, password: password}) do
    conn = post(conn, "/api/auth/sign-in", %{"email" => email, "password" => password})

    assert %{"session" => %{"user_id" => _, "workspace_id" => _}, "redirect" => "/dashboard"} =
             json_response(conn, 200)

    conn
  end

  test "sign up requires confirmation before login", %{conn: conn} do
    conn =
      post(conn, "/api/auth/sign-up", %{
        "email" => unique_email(),
        "password" => "super-secret-password",
        "name" => "API Tester"
      })

    assert conn.status == 201
    body = json_response(conn, 201)
    assert body["confirmation_required"] == true
    refute Map.has_key?(body, "session")
  end

  test "auth + workspace current", %{conn: conn} do
    credentials = create_confirmed_user()
    conn = sign_in_user(conn, credentials)

    conn = get(conn, "/api/workspaces/current")
    body = json_response(conn, 200)

    assert %{"workspace" => %{"name" => _}, "site_summary" => %{"count" => 0}} = body
  end

  test "sign in blocks unconfirmed password users", %{conn: conn} do
    password = "super-secret-password"

    {:ok, %{user: user}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Pending API User"
      })

    conn = post(conn, "/api/auth/sign-in", %{"email" => user.email, "password" => password})

    assert conn.status == 403
    assert json_response(conn, 403) == %{"error" => "email_not_confirmed"}
  end

  test "confirm email endpoint enables login", %{conn: conn} do
    password = "super-secret-password"

    {:ok, %{confirmation_token: confirmation_token, user: user}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Confirm API User"
      })

    conn = post(conn, "/api/auth/confirm-email", %{"token" => confirmation_token})

    assert json_response(conn, 200) == %{
             "confirmed" => true,
             "redirect" => "/auth?mode=sign_in&confirmed=1"
           }

    signed_in_conn =
      post(conn |> recycle(), "/api/auth/sign-in", %{
        "email" => user.email,
        "password" => password
      })

    assert %{"session" => %{"user_id" => _, "workspace_id" => _}} =
             json_response(signed_in_conn, 200)
  end

  test "site and integration lifecycle", %{conn: conn} do
    credentials = create_confirmed_user()
    conn = sign_in_user(conn, credentials)

    create_site_payload = %{
      "name" => "Main Site",
      "slug" => "main-site",
      "primaryDomain" => "example.test",
      "cmsType" => "wordpress",
      "defaultLanguage" => "en",
      "region" => "us"
    }

    conn = post(conn, "/api/sites", create_site_payload)
    site = json_response(conn, 201)
    site_id = site["id"]

    conn =
      post(conn, "/api/sites/#{site_id}/integrations/wordpress/connect", %{
        "credentials" => %{"token" => "x"}
      })

    assert %{"provider" => "wordpress", "status" => "connected"} = json_response(conn, 200)

    conn = get(conn, "/api/sites")
    assert %{"sites" => [%{"id" => ^site_id} | _]} = json_response(conn, 200)

    conn = get(conn, "/api/sites/#{site_id}")
    assert %{"site" => %{"id" => ^site_id}, "connectors" => [_ | _]} = json_response(conn, 200)
  end

  test "article generation and publish flow", %{conn: conn} do
    credentials = create_confirmed_user()
    conn = sign_in_user(conn, credentials)

    conn =
      post(conn, "/api/sites", %{
        "name" => "Publishing Site",
        "slug" => "publishing-site",
        "primaryDomain" => "publish.example",
        "cmsType" => "wordpress"
      })

    %{"id" => site_id} = json_response(conn, 201)

    conn =
      post(conn, "/api/articles", %{
        "siteId" => site_id,
        "title" => "How to Automate Blogging",
        "sourceType" => "keyword"
      })

    %{"article" => %{"id" => article_id}} = json_response(conn, 201)

    conn =
      post(conn, "/api/articles/#{article_id}/generate-draft", %{
        "primary_keyword" => "automated blogging"
      })

    assert %{"job" => %{"job_type" => "generate_draft", "status" => "completed"}} =
             json_response(conn, 200)

    long_markdown =
      Enum.join(
        List.duplicate(
          "This optimization pass seed gives the markdown body enough substance to pass the >100 word gate while still resembling a real editorial draft.",
          5
        ),
        " "
      )

    {:ok, %{article: _updated_article}} =
      Service.update_article(
        %{
          workspace_id: get_session(conn, :workspace_id),
          user_id: get_session(conn, :user_id)
        },
        article_id,
        %{"content_markdown" => long_markdown, "content_html" => "<p>#{long_markdown}</p>"}
      )

    conn = post(conn, "/api/articles/#{article_id}/seo-pass", %{})

    assert %{"job" => %{"job_type" => "seo_pass", "status" => "completed"}} =
             json_response(conn, 200)

    conn = post(conn, "/api/articles/#{article_id}/publish", %{"provider" => "wordpress"})
    assert %{"status" => "published", "article_status" => "published"} = json_response(conn, 200)
  end

  test "schedule, visibility, and billing endpoints", %{conn: conn} do
    credentials = create_confirmed_user()
    conn = sign_in_user(conn, credentials)

    conn =
      post(conn, "/api/sites", %{
        "name" => "Automation Site",
        "slug" => "automation-site",
        "primaryDomain" => "automation.example",
        "cmsType" => "wordpress"
      })

    %{"id" => site_id} = json_response(conn, 201)

    conn =
      post(conn, "/api/schedules", %{
        "siteId" => site_id,
        "sourceType" => "keyword",
        "cadence" => "daily",
        "maxPerRun" => 2,
        "sourceConfigJson" => %{"keywords" => ["ai", "seo"]}
      })

    %{"id" => schedule_id} = json_response(conn, 201)

    conn = post(conn, "/api/schedules/#{schedule_id}/pause", %{})
    assert %{"enabled" => false} = json_response(conn, 200)

    %SiteBrandDocument{}
    |> SiteBrandDocument.changeset(%{
      site_id: site_id,
      source_url: "https://automation.example",
      page_title: "Automation Site",
      content_markdown: "# Automation Site\n\nVisibility source content.",
      content_text: "Visibility source content.",
      status: "embedded",
      chunk_count: 1,
      scraped_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
    })
    |> Repo.insert!()

    conn =
      post(conn, "/api/visibility/projects", %{
        "siteId" => site_id,
        "brandDomain" => "automation.example",
        "keywords" => ["ai automation"]
      })

    %{"id" => project_id} = json_response(conn, 201)

    conn = post(conn, "/api/visibility/projects/#{project_id}/scan", %{})
    assert %{"scan_job_id" => _} = json_response(conn, 200)

    conn = get(conn, "/api/visibility/projects/#{project_id}/results")
    assert %{"project_id" => ^project_id, "citations" => [_ | _]} = json_response(conn, 200)

    conn = get(conn, "/api/billing/usage")
    assert %{"usage" => _} = json_response(conn, 200)

    conn = post(conn, "/api/billing/checkout", %{"plan" => "pro", "interval" => "monthly"})
    assert %{"checkout_url" => _} = json_response(conn, 200)

    conn = post(conn, "/api/billing/checkout", %{"plan" => "pro", "interval" => "annual"})
    assert %{"checkout_url" => checkout_url, "interval" => "yearly"} = json_response(conn, 200)
    assert checkout_url =~ "/pro/yearly"

    conn = post(conn, "/api/billing/portal", %{})
    assert %{"error" => "customer_portal_unavailable"} = json_response(conn, 422)
  end

  test "gsc sync and site inspector endpoints return persisted live results", %{conn: conn} do
    credentials = create_confirmed_user()
    conn = sign_in_user(conn, credentials)

    conn =
      post(conn, "/api/sites", %{
        "name" => "Inspector Site",
        "slug" => "inspector-site",
        "primaryDomain" => "inspector.example",
        "cmsType" => "wordpress"
      })

    %{"id" => site_id} = json_response(conn, 201)

    conn =
      post(conn, "/api/sites/#{site_id}/gsc/connect", %{
        "propertyId" => "sc-domain:inspector.example",
        "displayName" => "Inspector Property"
      })

    assert %{"provider" => "gsc", "status" => "connected"} = json_response(conn, 200)

    conn = post(conn, "/api/sites/#{site_id}/gsc/sync", %{})
    assert %{"property_count" => 1, "snapshot_count" => snapshot_count} = json_response(conn, 200)
    assert snapshot_count > 0

    conn = get(conn, "/api/sites/#{site_id}/analytics/summary")

    assert %{
             "kpis" => %{"clicks" => clicks, "impressions" => impressions},
             "series" => [_ | _]
           } = json_response(conn, 200)

    assert clicks > 0
    assert impressions > 0

    conn =
      post(conn, "/api/site-inspector/run", %{
        "siteId" => site_id,
        "url" => "https://inspector.example"
      })

    assert %{
             "cached_summary" => %{
               "summary" => "Inspected 3 pages from inspector.example",
               "pages_crawled" => 3,
               "metadata_issues" => 2
             },
             "inspection_job_id" => _job_id
           } = json_response(conn, 200)
  end

  test "webhook endpoints return explicit client errors when verification prerequisites are missing",
       %{conn: conn} do
    stripe_error = conn |> post("/api/webhooks/stripe", %{"data" => %{}}) |> json_response(422)
    assert stripe_error["error"] in ["webhook_secret_missing", "webhook_signature_missing"]

    shopify_error =
      conn |> recycle() |> post("/api/webhooks/shopify", %{"data" => %{}}) |> json_response(422)

    assert shopify_error["error"] in ["webhook_secret_missing", "webhook_signature_missing"]
  end
end
