defmodule AutopublishAiWeb.Dashboard.RouteContractTest do
  use AutopublishAiWeb.ConnCase, async: true

  import Ecto.Query
  import Phoenix.LiveViewTest

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo

  defp auth_conn(conn), do: conn

  defp assert_route_html_contains(conn, path, expected_fragments) do
    {:ok, _view, html} = live(conn, path)

    Enum.each(List.wrap(expected_fragments), fn fragment ->
      assert html =~ fragment, "Expected #{path} to contain #{fragment}"
    end)
  end

  defp assert_site_selector_redirect(conn, path) do
    result = live(conn, path)

    assert {:error, {:live_redirect, %{to: "/dashboard/sites"}}} = result
    {:ok, _view, html} = follow_redirect(result, conn)

    assert html =~ "Sites"
    assert html =~ "Select a site to continue."
  end

  defp assert_missing_site_redirect(conn, path) do
    result = live(conn, path)

    assert {:error, {:live_redirect, %{to: "/dashboard/sites"}}} = result
    {:ok, _view, html} = follow_redirect(result, conn)

    assert html =~ "Sites"
    assert html =~ "Site not found."
  end

  defp insert_article(site, workspace, title, slug) do
    %Article{}
    |> Article.create_changeset(%{
      site_id: site.id,
      tenant: workspace.tenant,
      language: "en",
      title: title,
      slug: slug,
      status: "draft",
      source_type: "keyword"
    })
    |> Repo.insert!()
  end

  setup do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "dashboard-contract-#{suffix}@example.com",
        name: "Dashboard Contract #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Dashboard Contract Workspace #{suffix}",
        slug: "dashboard-contract-workspace-#{suffix}",
        tenant: "dashboard-contract-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "scale",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %Subscription{}
    |> Subscription.changeset(%{
      workspace_id: workspace.id,
      provider: "lemon_squeezy",
      plan_key: "scale",
      billing_interval: "monthly",
      status: "active",
      extra_site_count: 0
    })
    |> Repo.insert!()

    sites =
      [
        %{
          name: "Northstar Editorial",
          slug: "northstar-editorial-#{suffix}",
          primary_domain: "northstar-#{suffix}.example.com",
          cms_type: "managed"
        },
        %{
          name: "Client Site A",
          slug: "client-site-a-#{suffix}",
          primary_domain: "client-a-#{suffix}.example.com",
          cms_type: "wordpress"
        }
      ]
      |> Enum.map(fn site_attrs ->
        %Site{}
        |> Site.create_changeset(
          Map.merge(site_attrs, %{
            workspace_id: workspace.id,
            tenant: workspace.tenant,
            default_language: "en",
            region: "us",
            status: "active"
          })
        )
        |> Repo.insert!()
      end)
      |> Enum.map(fn site ->
        {:ok, %{site: onboarded_site}} =
          Service.onboard_site(
            %{workspace_id: workspace.id},
            site.id,
            %{"landing_page_url" => "https://#{site.primary_domain}"}
          )

        onboarded_site
      end)

    session = SessionManager.create_session!(user.id, workspace.id)

    conn =
      build_conn()
      |> Plug.Test.init_test_session(%{
        authenticated: true,
        session_token: session.token,
        workspace_id: workspace.id,
        user_id: user.id
      })

    {:ok, conn: conn, workspace: workspace, sites: sites}
  end

  describe "global route contract" do
    test "dashboard routes keep the selected locale in LiveView navigation", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard?locale=es")

      assert html =~ ~s(<html lang="es")
      assert html =~ "/dashboard/sites?locale=es"
    end

    test "renders the documented navigation and empty states", %{conn: conn} do
      conn = auth_conn(conn)

      Enum.each(
        [
          {"/dashboard",
           [
             "Dashboard",
             "Nothing is published yet",
             "Find keywords",
             "Manage add-ons",
             "$25/site adds 100 AI posts and +2 seats"
           ]},
          {"/dashboard/sites", ["Sites", "Choose a site to continue.", "+ Add Site"]},
          {"/dashboard/sites/new",
           ["Add Site", "Create a publishing destination", "Create Site"]},
          {"/dashboard/articles", ["Articles", "No articles yet", "Create first article"]},
          {"/dashboard/auto-blogging", ["No site selected"]},
          {"/dashboard/bulk-generate",
           [
             "No batches yet",
             "Task ID · Articles · Credits · Status · Created at",
             "Generate batches immediately."
           ]},
          {"/dashboard/ai-visibility", ["AI Search Visibility", "No scans yet"]},
          {"/dashboard/micro-tools",
           [
             "Content Tools",
             "Search Snippet Generator",
             "/dashboard/micro-tools/keyword-density"
           ]},
          {"/dashboard/micro-tools/meta-description-generator",
           [
             "Search Snippet Generator",
             "Generate",
             "Results will appear here after you generate."
           ]},
          {"/dashboard/micro-tools/keyword-density",
           ["Keyword Focus", "Generate", "Results will appear here after you generate."]},
          {"/dashboard/billing", ["Subscription", "Manage", "Manage add-ons"]},
          {"/dashboard/team", ["Team", "Members", "+ Invite"]},
          {"/dashboard/settings", ["Settings", "Brand", "Save Changes"]}
        ],
        fn {path, fragments} -> assert_route_html_contains(conn, path, fragments) end
      )

      Enum.each(
        [
          "/dashboard/keyword-research",
          "/dashboard/articles/new",
          "/dashboard/youtube-to-blog",
          "/dashboard/analytics",
          "/dashboard/site-inspector"
        ],
        fn path -> assert_site_selector_redirect(conn, path) end
      )
    end
  end

  describe "site-scoped route contract" do
    test "renders the site-specific workflow surfaces", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)

      Enum.each(
        [
          {"/dashboard/sites/#{site.slug}",
           ["Site Settings", "Brand", "Theme", "Domains", "Save Changes"]},
          {"/dashboard/sites/#{site.slug}/keyword-research",
           [
             "Keyword Research for #{site.name}",
             "Generate keyword pages from your site",
             "Create page 1"
           ]},
          {"/dashboard/sites/#{site.slug}/articles",
           ["Articles", "No articles yet", "Create first article"]},
          {"/dashboard/sites/#{site.slug}/articles/new",
           [
             "New Article",
             "Create the article shell from saved research",
             "Title",
             "Slug",
             "Open Article Editor"
           ]},
          {"/dashboard/sites/#{site.slug}/youtube-to-blog",
           ["Create from video", "No YouTube drafts yet", "Paste YouTube URL here..."]},
          {"/dashboard/sites/#{site.slug}/auto-blogging",
           [
             "No auto-blogging schedule is running",
             "+ Start with Keywords",
             "+ Start with YouTube"
           ]},
          {"/dashboard/sites/#{site.slug}/bulk-generate",
           [
             "No batches yet",
             "Task ID · Articles · Credits · Status · Created at",
             "Generate batches immediately."
           ]},
          {"/dashboard/sites/#{site.slug}/ai-visibility",
           ["AI Search Visibility", "No scans yet", "Refresh Scan"]},
          {"/dashboard/sites/#{site.slug}/analytics",
           ["Google Search Console is not connected", "Open Search Console setup"]},
          {"/dashboard/sites/#{site.slug}/site-inspector",
           ["Site Inspector", "Run a crawl to inspect this site", "New crawl"]},
          {"/dashboard/sites/#{site.slug}/micro-tools",
           [
             "Content Tools",
             "/dashboard/sites/#{site.slug}/micro-tools/meta-description-generator",
             "/dashboard/sites/#{site.slug}/micro-tools/keyword-density"
           ]},
          {"/dashboard/sites/#{site.slug}/micro-tools/meta-description-generator",
           [
             "Search Snippet Generator",
             "Generate",
             "Results will appear here after you generate."
           ]},
          {"/dashboard/sites/#{site.slug}/micro-tools/keyword-density",
           ["Keyword Focus", "Generate", "Results will appear here after you generate."]},
          {"/dashboard/sites/#{site.slug}/brand-analysis",
           [
             "No brand analysis yet",
             "Brand analysis needs articles",
             "No articles are available yet.",
             "Refresh analysis"
           ]},
          {"/dashboard/sites/#{site.slug}/domains",
           [
             "Custom Domains",
             "No custom domain connected yet",
             "Manage add-ons",
             "Each extra Scale site adds one custom domain, 100 AI posts, and +2 seats.",
             "cname.autopublishai.com"
           ]},
          {"/dashboard/sites/#{site.slug}/integrations",
           ["No integrations connected", "Connect WordPress"]},
          {"/dashboard/sites/#{site.slug}/integrations/wordpress",
           ["Connect WordPress", "API Key", "Base URL"]}
        ],
        fn {path, fragments} -> assert_route_html_contains(conn, path, fragments) end
      )
    end

    test "invalid site slugs redirect to the site selector", %{conn: conn} do
      conn = auth_conn(conn)

      assert_missing_site_redirect(conn, "/dashboard/sites/missing-site")
    end
  end

  describe "article routes" do
    test "global and site-scoped article detail routes share the editor contract", %{
      conn: conn,
      workspace: workspace,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      {:ok, _view, html} = live(conn, "/dashboard/articles")
      assert html =~ "No articles yet"
      assert html =~ "Create first article"

      assert_site_selector_redirect(conn, "/dashboard/articles/new")

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")
      assert html =~ "No articles yet"
      assert html =~ "Create first article"

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")
      assert html =~ "No keyword rows yet"
      assert html =~ "Open Keyword Research"

      article = insert_article(site, workspace, "Editorial Strategy", "editorial-strategy")

      Enum.each(
        [
          "/dashboard/articles/#{article.id}",
          "/dashboard/sites/#{site.slug}/articles/#{article.id}"
        ],
        fn path ->
          {:ok, _view, html} = live(conn, path)

          assert html =~ "Article Editor"
          assert html =~ "Draft, review, then publish"
          assert html =~ ~s(id="article-editor-sync-state")
          refute html =~ "Auto-sync every 10s"
          assert html =~ "Optimize"
          assert html =~ "Publish"
        end
      )
    end
  end

  describe "site isolation" do
    test "site-scoped article lists stay isolated while the global list sees both", %{
      conn: conn,
      workspace: workspace,
      sites: [site_one, site_two]
    } do
      conn = auth_conn(conn)

      article_one = insert_article(site_one, workspace, "Northstar Outline", "northstar-outline")
      article_two = insert_article(site_two, workspace, "Client Brief", "client-brief")

      {:ok, _view, global_html} = live(conn, "/dashboard/articles")
      assert global_html =~ article_one.title
      assert global_html =~ article_two.title

      {:ok, _view, site_one_html} = live(conn, "/dashboard/sites/#{site_one.slug}/articles")
      assert site_one_html =~ article_one.title
      refute site_one_html =~ article_two.title

      {:ok, _view, site_two_html} = live(conn, "/dashboard/sites/#{site_two.slug}/articles")
      assert site_two_html =~ article_two.title
      refute site_two_html =~ article_one.title
    end
  end

  describe "site selector" do
    test "renders the add-site empty state when the workspace has no sites", %{
      conn: conn,
      workspace: workspace
    } do
      conn = auth_conn(conn)

      Repo.delete_all(from site in Site, where: site.workspace_id == ^workspace.id)

      {:ok, _view, html} = live(conn, "/dashboard/sites")

      assert html =~ "No sites yet"
      assert html =~ "Add your first site"
    end

    test "non-overview dashboard routes redirect to the site selector when the workspace has no sites",
         %{conn: conn, workspace: workspace} do
      conn = auth_conn(conn)

      Repo.delete_all(from site in Site, where: site.workspace_id == ^workspace.id)

      Enum.each(
        [
          "/dashboard/articles",
          "/dashboard/articles/new",
          "/dashboard/articles/missing-article",
          "/dashboard/auto-blogging",
          "/dashboard/bulk-generate",
          "/dashboard/keyword-research",
          "/dashboard/youtube-to-blog",
          "/dashboard/analytics",
          "/dashboard/site-inspector",
          "/dashboard/brand-analysis",
          "/dashboard/ai-visibility",
          "/dashboard/micro-tools",
          "/dashboard/micro-tools/meta-description-generator",
          "/dashboard/integrations",
          "/dashboard/integrations/wordpress",
          "/dashboard/billing",
          "/dashboard/team",
          "/dashboard/settings"
        ],
        fn path -> assert_site_selector_redirect(conn, path) end
      )

      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "Dashboard"
      assert html =~ "Nothing is published yet"
    end
  end

  describe "custom domains" do
    test "renders the documented wizard landing state", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      assert html =~ "Custom Domains"
      assert html =~ "Manage add-ons"
      assert html =~ "No custom domain connected yet"
      assert html =~ "cname.autopublishai.com"

      html = render_click(view, "open_domain_wizard")

      assert html =~ "Connect a custom domain"

      assert html =~ "Manual CNAME instructions are always available."
    end

    test "wizard step 2 should expose the manual DNS target only", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      _html =
        view
        |> element("button[phx-click='open_domain_wizard']")
        |> render_click()

      html =
        view
        |> element("form[phx-submit='next_domain_wizard_step']")
        |> render_submit(%{"domain_wizard" => %{"domain" => "blog-#{site.id}.example.com"}})

      assert html =~ "Manual CNAME"
      assert html =~ "cname.autopublishai.com"
      refute html =~ "Cloudflare OAuth"
      refute html =~ "Provider tabs"
      refute html =~ "Other DNS"
    end
  end

  describe "integration routes" do
    test "global integrations should render the integrations surface", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/integrations")

      assert html =~ "Integrations"
      assert html =~ "Choose a site to connect integrations."
      assert html =~ "Connect WordPress"
    end
  end
end
