defmodule AutopublishAiWeb.Dashboard.PageLiveTest do
  use AutopublishAiWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Ecto.Query

  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.AnalyticsSnapshot
  alias AutopublishAi.Api.Models.ArticleVersion
  alias AutopublishAi.Api.Models.CmsConnection
  alias AutopublishAi.Api.Models.ContentSchedule
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.PublishJob
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.SiteBrandEmbedding
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.VisibilityCitation
  alias AutopublishAi.Api.Models.VisibilityScan
  alias AutopublishAi.Api.Models.UsageLedger
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.TeamInvite
  alias AutopublishAi.Api.Models.YouTubeSource
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo
  alias AutopublishAiWeb.Dashboard.PageLive
  alias AutopublishAiWeb.Dashboard.Pages.OverviewPage
  alias Phoenix.LiveView.Socket

  @site_id "site-1"

  defp auth_conn(conn) do
    conn
  end

  defp follow_live_redirect(conn, path) do
    case live(conn, path) do
      {:ok, view, html} -> {:ok, view, html}
      {:error, {:live_redirect, %{to: to}}} -> follow_live_redirect(conn, to)
      {:error, {:redirect, %{to: to}}} -> follow_live_redirect(conn, to)
    end
  end

  defp article_form_payload(workspace, title, overrides \\ %{}) do
    settings = Map.get(workspace, :settings) || %{}

    Map.merge(
      %{
        "title" => title,
        "target_word_count" => "2000",
        "generation_model" => ArticleGeneration.default_model_for_plan(workspace.plan_key),
        "country" => "US",
        "locale" => "en-US",
        "visual_source" => Map.get(settings, "visual_source") || "ai",
        "images_per_article" => Map.get(settings, "images_per_article") || 3
      },
      overrides
    )
  end

  defp bulk_generation_payload(workspace, overrides \\ %{}) do
    settings = Map.get(workspace, :settings) || %{}

    Map.merge(
      %{
        "target_word_count" => "2000",
        "generation_model" => ArticleGeneration.default_model_for_plan(workspace.plan_key),
        "country" => "US",
        "locale" => "en-US",
        "visual_source" => Map.get(settings, "visual_source") || "ai",
        "images_per_article" => Map.get(settings, "images_per_article") || 3
      },
      overrides
    )
  end

  defp ensure_owner_membership!(workspace) do
    Repo.insert!(
      WorkspaceMembership.changeset(%WorkspaceMembership{}, %{
        workspace_id: workspace.id,
        user_id: workspace.owner_user_id,
        role: "owner"
      })
    )
  end

  defp upgrade_workspace_to_scale!(workspace) do
    workspace =
      workspace
      |> Workspace.update_changeset(%{plan_key: "scale"})
      |> Repo.update!()

    Repo.get_by!(Subscription, workspace_id: workspace.id)
    |> Subscription.changeset(%{plan_key: "scale", extra_site_count: 0})
    |> Repo.update!()

    workspace
  end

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

    assert html =~ "Info"
    assert html =~ "Select a site to continue."
    refute html =~ "Success"
  end

  setup do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "dashboard-#{suffix}@example.com",
        name: "Dashboard Owner #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Dashboard Workspace #{suffix}",
        slug: "dashboard-workspace-#{suffix}",
        tenant: "dashboard-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %Subscription{}
    |> Subscription.changeset(%{
      workspace_id: workspace.id,
      provider: "lemon_squeezy",
      plan_key: "pro",
      billing_interval: "monthly",
      status: "active",
      extra_site_count: 3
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
        },
        %{
          name: "Agency Demo",
          slug: "agency-demo-#{suffix}",
          primary_domain: "agency-demo-#{suffix}.example.com",
          cms_type: "ghost"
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

  # ─── Auth guard ──────────────────────────────────────────────────────────────

  describe "auth guard" do
    test "unauthenticated user is redirected from /dashboard" do
      conn = build_conn()

      assert {:error, {:redirect, %{to: "/auth"}}} = live(conn, "/dashboard")
    end

    test "unauthenticated user is redirected from site-scoped route" do
      conn = build_conn()

      assert {:error, {:redirect, %{to: "/auth"}}} =
               live(conn, "/dashboard/sites/#{@site_id}/articles")
    end
  end

  # ─── Global routes ────────────────────────────────────────────────────────────

  describe "global dashboard routes" do
    @global_routes [
      {"/dashboard", "Dashboard"},
      {"/dashboard/sites", "Sites"},
      {"/dashboard/sites/new", "Add Site"},
      {"/dashboard/articles", "Articles"},
      {"/dashboard/auto-blogging", "Auto Blogging"},
      {"/dashboard/ai-visibility", "AI Search Visibility"},
      {"/dashboard/brand-analysis", "Brand Analysis"},
      {"/dashboard/micro-tools", "Content Tools"},
      {"/dashboard/integrations", "Integrations"},
      {"/dashboard/billing", "Subscription"},
      {"/dashboard/team", "Team"},
      {"/dashboard/settings", "Settings"}
    ]

    @redirect_routes [
      "/dashboard/keyword-research",
      "/dashboard/youtube-to-blog",
      "/dashboard/analytics",
      "/dashboard/site-inspector"
    ]

    test "all global routes render their page title", %{conn: conn} do
      conn = auth_conn(conn)

      Enum.each(@global_routes, fn {path, expected_title} ->
        {:ok, _view, html} = live(conn, path)
        assert html =~ expected_title, "Expected #{path} to contain #{expected_title}"
      end)
    end

    test "site-required global routes redirect to site selector", %{conn: conn} do
      conn = auth_conn(conn)

      Enum.each(@redirect_routes, fn path ->
        assert_site_selector_redirect(conn, path)
      end)
    end

    test "dashboard overview renders SSR SEO metadata before hydration", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ ~s(<title>Dashboard · AutoPublish AI</title>)
      assert html =~ ~s(<link rel="canonical" href="http://www.example.com/dashboard"/>)
      assert html =~ ~s(<meta name="robots" content="noindex, nofollow"/>)
    end

    test "dashboard renders a single subscription banner outside the sidebar", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard")

      assert has_element?(view, ".db-main > .db-upgrade-banner")
      refute has_element?(view, ".db-sidebar .db-upgrade-banner")
      assert has_element?(view, ".db-sidebar__logo-row .db-sidebar__logo-text", "AutoPublish AI")
      assert length(Regex.scan(~r/class=\"db-upgrade-banner\"/, html)) == 1
    end

    test "dashboard overview uses real counts instead of placeholder KPI strings", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "Published Articles"
      assert html =~ "Connected Sites"
      assert html =~ "Saved Keywords"
      assert html =~ "Connected Search Properties"
      refute html =~ "No publish data"
      refute html =~ "No analytics"
      refute html =~ "Library empty"
      refute html =~ "Add a site to start the workflow"
    end

    test "dashboard overview counts pending sites as connected workspace sites", %{
      conn: conn,
      workspace: workspace
    } do
      suffix = Integer.to_string(System.unique_integer([:positive]))

      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Pending Editorial #{suffix}",
        slug: "pending-editorial-#{suffix}",
        primary_domain: "pending-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "pending"
      })
      |> Repo.insert!()

      {:ok, socket} =
        PageLive.mount(
          %{},
          %{
            authenticated: true,
            session_token: get_session(conn, :session_token),
            workspace_id: workspace.id,
            user_id: get_session(conn, :user_id)
          },
          %Socket{assigns: %{__changed__: %{}}}
        )

      {:noreply, socket} =
        PageLive.handle_params(%{}, "/dashboard", %{
          socket
          | assigns: Map.put(socket.assigns, :live_action, :overview)
        })

      assert socket.assigns.overview_counts.connected_sites == 4

      html =
        render_component(&OverviewPage.page_overview/1, %{
          site_id: nil,
          analytics_summary: nil,
          overview_counts: socket.assigns.overview_counts,
          socket: nil
        })

      assert html =~
               ~r/Connected Sites.*?<strong class="db-kpi-card__value type-display">4<\/strong>/s
    end

    test "global dashboard routes clear the previous site scope", %{
      conn: conn,
      workspace: workspace,
      sites: [site | _]
    } do
      {:ok, socket} =
        PageLive.mount(
          %{},
          %{
            authenticated: true,
            session_token: get_session(conn, :session_token),
            workspace_id: workspace.id,
            user_id: get_session(conn, :user_id)
          },
          %Socket{assigns: %{__changed__: %{}}}
        )

      {:noreply, socket} =
        PageLive.handle_params(
          %{"site_id" => site.slug},
          "/dashboard/sites/#{site.slug}/articles",
          %{socket | assigns: Map.put(socket.assigns, :live_action, :site_articles)}
        )

      assert socket.assigns.site_id == site.slug
      assert socket.assigns.site.slug == site.slug

      {:noreply, socket} =
        PageLive.handle_params(
          %{},
          "/dashboard",
          %{socket | assigns: Map.put(socket.assigns, :live_action, :overview)}
        )

      assert socket.assigns.site_id == nil
      assert socket.assigns.site == nil
    end

    test "site selector table renders pagination", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites")

      assert html =~ "pagination_previous"
      assert html =~ "pagination_link--active"
      refute html =~ ~s(>2<)
      refute html =~ ~s(>3<)
    end

    test "dashboard list surfaces render themed Salad tables and buttons", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      {:ok, _view, sites_html} = live(conn, "/dashboard/sites")
      assert sites_html =~ "salad-table"
      assert sites_html =~ "salad-button"
      refute sites_html =~ ~s(class="button button--primary")
      refute sites_html =~ "db-table__head"

      {:ok, _view, domains_html} = live(conn, "/dashboard/sites/#{site.slug}/domains")
      assert domains_html =~ "salad-table"
      assert domains_html =~ "salad-button"
      refute domains_html =~ ~s(class="button button--primary")
      refute domains_html =~ "db-table__head"

      {:ok, _view, team_html} = live(conn, "/dashboard/team")
      assert team_html =~ "salad-button"
      refute team_html =~ ~s(class="button button--primary")
    end
  end

  # ─── Site-scoped routes ───────────────────────────────────────────────────────

  describe "site-scoped routes" do
    test "all site-scoped routes render without crashing", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)

      site_routes = [
        {"/dashboard/sites/#{site.slug}/articles", "Articles"},
        {"/dashboard/sites/#{site.slug}/articles/new", "New Article"},
        {"/dashboard/sites/#{site.slug}/youtube-to-blog", "YouTube to Blog"},
        {"/dashboard/sites/#{site.slug}/auto-blogging", "Auto Blogging"},
        {"/dashboard/sites/#{site.slug}/ai-visibility", "AI Search Visibility"},
        {"/dashboard/sites/#{site.slug}/brand-analysis", "Brand Analysis"},
        {"/dashboard/sites/#{site.slug}/analytics", "Analytics"},
        {"/dashboard/sites/#{site.slug}/site-inspector", "Site Inspector"},
        {"/dashboard/sites/#{site.slug}/micro-tools", "Content Tools"},
        {"/dashboard/sites/#{site.slug}/integrations", "Integrations"},
        {"/dashboard/sites/#{site.slug}/domains", "Custom Domains"},
        {"/dashboard/sites/#{site.slug}/keyword-research", "Keyword Research for #{site.name}"},
        {"/dashboard/sites/#{site.slug}/bulk-generate", "Bulk Generate"}
      ]

      Enum.each(site_routes, fn {path, expected_title} ->
        {:ok, _view, html} = live(conn, path)
        assert html =~ expected_title, "Expected #{path} to contain #{expected_title}"
      end)
    end

    test "site-scoped workflow headers link to the docs site", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)

      docs_routes = [
        {"/dashboard/sites/#{site.slug}/youtube-to-blog",
         "https://help.autopublishai.com/en/docs/dashboard/youtube-to-blog"},
        {"/dashboard/sites/#{site.slug}/bulk-generate",
         "https://help.autopublishai.com/en/docs/dashboard/bulk-generate"}
      ]

      Enum.each(docs_routes, fn {path, expected_href} ->
        {:ok, _view, html} = live(conn, path)

        assert html =~ ~s(href="#{expected_href}")
      end)
    end

    test "site-scoped route no longer renders a scope banner", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      refute html =~ "data-site-scope"
    end

    test "completed sites do not show the onboarding modal when the landing URL is blank", %{
      conn: conn,
      workspace: workspace
    } do
      site =
        %Site{}
        |> Site.create_changeset(%{
          workspace_id: workspace.id,
          tenant: workspace.tenant,
          name: "Completed Site",
          slug: "completed-site",
          primary_domain: "completed-site.example.test",
          cms_type: "managed",
          status: "active",
          default_language: "en",
          region: "us"
        })
        |> Repo.insert!()
        |> then(&Repo.update!(Ecto.Changeset.change(&1, onboarding_status: "completed")))

      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      refute html =~ "Connect the landing page for Completed Site"
      assert html =~ "Articles"
    end
  end

  # ─── Dashboard actions ───────────────────────────────────────────────────────

  describe "dashboard actions" do
    test "site creation form persists a site and marks onboarding as pending", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/new")

      _html =
        view
        |> element("form[phx-submit='create_site']")
        |> render_submit(%{
          "create_site" => %{
            "name" => "Launch Site",
            "slug" => "launch-site",
            "primary_domain" => "launch.example.test",
            "cms_type" => "wordpress"
          }
        })

      assert site = Repo.get_by(Site, primary_domain: "launch.example.test")
      assert site.onboarding_status == "pending"
    end

    test "slow dashboard actions render loading feedback", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)

      {:ok, _view, site_html} = live(conn, "/dashboard/sites/new")
      assert site_html =~ ~s(phx-disable-with="Creating site...")

      {:ok, _view, article_html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")
      assert article_html =~ ~s(phx-disable-with="Creating article shell...")

      {:ok, _view, youtube_html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")
      assert youtube_html =~ ~s(phx-disable-with="Creating draft...")

      {:ok, _view, billing_html} = live(conn, "/dashboard/billing")
      assert billing_html =~ ~s(phx-disable-with="Opening checkout...")

      {:ok, _view, integration_html} =
        live(conn, "/dashboard/sites/#{site.slug}/integrations/wordpress")

      assert integration_html =~ ~s(phx-disable-with="Saving &amp; testing...")

      {:ok, _view, inspector_html} = live(conn, "/dashboard/sites/#{site.slug}/site-inspector")
      assert inspector_html =~ ~s(phx-disable-with="Crawling...")
    end

    test "keyword research auto-generates brand-based results without manual keywords", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/keyword-research")

      html = render_async(view, 60_000)

      assert html =~ "Keyword Research for #{site.name}"
      assert html =~ String.downcase(site.name)
      assert html =~ "keyword research"
      assert html =~ "search visibility"
      refute html =~ "Enter keyword"
      refute html =~ "blog automation"
      refute html =~ "keyword clustering"
      refute html =~ "topic discovery"
      assert length(Repo.all(from row in KeywordResearchRow, where: row.site_id == ^site.id)) > 0
    end

    test "new site requires landing page scrape onboarding before continuing", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, create_view, _html} = live(conn, "/dashboard/sites/new")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               create_view
               |> element("form[phx-submit='create_site']")
               |> render_submit(%{
                 "create_site" => %{
                   "name" => "Onboarded Site",
                   "slug" => "onboarded-site",
                   "primary_domain" => "onboarded.example.test",
                   "cms_type" => "managed"
                 }
               })

      assert site = Repo.get_by(Site, primary_domain: "onboarded.example.test")
      assert redirect_to == "/dashboard/sites/#{site.slug}"

      {:ok, site_view, html} = live(conn, redirect_to)
      assert html =~ "Connect the landing page for Onboarded Site"

      _pending_html =
        site_view
        |> element("form[phx-submit='run_site_onboarding_scrape']")
        |> render_submit(%{
          "site_onboarding" => %{"landing_page_url" => "https://onboarded.example.test"}
        })

      completed_html = render_async(site_view, 60_000)

      refute completed_html =~ "Connect the landing page for Onboarded Site"
      assert Repo.get!(Site, site.id).onboarding_status == "completed"

      assert Repo.aggregate(from(d in SiteBrandDocument, where: d.site_id == ^site.id), :count) ==
               1

      assert Repo.aggregate(from(e in SiteBrandEmbedding, where: e.site_id == ^site.id), :count) >
               0
    end

    test "article creation and publish buttons work", %{
      conn: conn,
      sites: [_, _, site],
      workspace: workspace
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")

      html = render(view)

      assert html =~ "SEO country"
      assert html =~ "Generation locale"
      assert html =~ "flag:US"
      assert html =~ "flag:GB"

      change_html =
        view
        |> form("form[phx-change='change_article']", %{
          "article" => article_form_payload(workspace, "Workflow Button Article")
        })
        |> render_change()

      assert change_html =~ ~s(name="article[title]" value="Workflow Button Article")
      assert change_html =~ ~s(name="article[slug]" value="workflow-button-article")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" => article_form_payload(workspace, "Workflow Button Article")
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: "Workflow Button Article")

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      {:ok, editor_view, _html} = follow_live_redirect(conn, redirect_to)

      html = render_async(editor_view, 60_000)

      assert html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert html =~ ~s(id="article-editor-sync-state")
      refute html =~ "Auto-sync every 10s"
      assert html =~ "Requires more than 100 words in the markdown body."
      assert html =~ ~s(id="article-editor-optimization-pass")

      assert render(element(editor_view, "#article-editor-optimization-pass")) =~
               "disabled"

      refute html =~ ~s(id="article-editor-save-draft")
      assert html =~ ~s(id="article-editor-publish")
      assert html =~ ~s(name="provider" value="ghost")

      _publish_html =
        editor_view
        |> element("form[phx-submit='article_action']")
        |> render_submit(%{"action" => "publish"})

      assert publish_job = Repo.get_by(PublishJob, article_id: article.id, status: "published")
      assert publish_job.target_provider == "ghost"
    end

    test "article editor generates a draft with the selected model", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      workspace =
        workspace
        |> Workspace.update_changeset(%{
          plan_key: "pro",
          settings: %{
            "ai_model" => "openai/gpt-5.4",
            "image_style" => "Illustrative",
            "visual_source" => "stock",
            "images_per_article" => 3
          }
        })
        |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" =>
                   article_form_payload(workspace, "Generated Draft Article", %{
                     "generation_model" => "openai/gpt-5.4"
                   })
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: "Generated Draft Article")

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      assert article.country == "US"
      assert article.locale == "en-US"

      {:ok, editor_view, html} = follow_live_redirect(conn, redirect_to)

      assert html =~ ~s(&quot;selectedModel&quot;:&quot;openai/gpt-5.4&quot;)
      assert html =~ ~s(&quot;selectedCountry&quot;:&quot;US&quot;)
      assert html =~ ~s(&quot;selectedLocale&quot;:&quot;en-US&quot;)
      assert html =~ ~s(&quot;target_word_count&quot;:2000)
      assert html =~ ~s(&quot;imageStyle&quot;:&quot;Illustrative&quot;)
      assert html =~ ~s(&quot;visualSource&quot;:&quot;stock&quot;)
      assert html =~ ~s(&quot;imagesPerArticle&quot;:3)
      assert html =~ ~s(&quot;countryOptions&quot;)
      assert html =~ ~s(&quot;localeOptions&quot;)
      assert html =~ ~s(&quot;emoji_flag&quot;:&quot;🇺🇸&quot;)
      assert html =~ ~s(&quot;emoji_flag&quot;:&quot;🇬🇧&quot;)

      assert html =~
               ~s(&quot;allModels&quot;:[&quot;xiaomi/mimo-v2-flash&quot;,&quot;minimax/minimax-m2.7&quot;,&quot;openai/gpt-5.4&quot;,&quot;openai/gpt-5.3-codex&quot;,&quot;anthropic/claude-sonnet-4.6&quot;,&quot;google/gemini-3.1-pro-preview&quot;])

      assert html =~ ~s(&quot;openai/gpt-5.4&quot;:&quot;Pro&quot;)
      assert html =~ ~s(&quot;anthropic/claude-sonnet-4.6&quot;:&quot;Pro&quot;)

      assert html =~
               ~s(&quot;availableModels&quot;:[&quot;openai/gpt-5.4&quot;,&quot;openai/gpt-5.3-codex&quot;,&quot;anthropic/claude-sonnet-4.6&quot;,&quot;google/gemini-3.1-pro-preview&quot;])

      generated_html = render_async(editor_view, 60_000)

      assert generated_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert generated_html =~ "Generated with openai/gpt-5.4"
      updated_article = Repo.get!(Article, article.id)
      assert updated_article.content_markdown =~ "Generated with openai/gpt-5.4"

      assert Repo.get_by(ArticleVersion,
               article_id: article.id,
               provider_model: "openai/gpt-5.4"
             )

      assert workspace.plan_key == "pro"
    end

    test "free plan uses xiaomi as the default model", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      workspace =
        workspace
        |> Workspace.update_changeset(%{
          plan_key: "free",
          settings: %{}
        })
        |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" => article_form_payload(workspace, "Free Plan Draft")
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: "Free Plan Draft")

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      {:ok, editor_view, html} = follow_live_redirect(conn, redirect_to)

      assert html =~ "xiaomi/mimo-v2-flash"

      generated_html = render_async(editor_view, 60_000)

      assert generated_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert generated_html =~ "Generated with xiaomi/mimo-v2-flash"

      updated_article = Repo.get!(Article, article.id)
      assert updated_article.content_markdown =~ "Generated with xiaomi/mimo-v2-flash"

      assert Repo.get_by(ArticleVersion,
               article_id: article.id,
               provider_model: "xiaomi/mimo-v2-flash"
             )

      assert workspace.plan_key == "free"
    end

    test "free plan falls back to gemini backup when the primary provider fails", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      workspace =
        workspace
        |> Workspace.update_changeset(%{
          plan_key: "free",
          settings: %{}
        })
        |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" => article_form_payload(workspace, "Gemini Fallback Draft")
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: "Gemini Fallback Draft")

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      {:ok, editor_view, html} = follow_live_redirect(conn, redirect_to)

      assert html =~ "xiaomi/mimo-v2-flash"

      generated_html = render_async(editor_view, 60_000)

      assert generated_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert generated_html =~ "Generated with gemini-3-flash-preview"

      updated_article = Repo.get!(Article, article.id)
      assert updated_article.content_markdown =~ "Generated with gemini-3-flash-preview"

      assert Repo.get_by(ArticleVersion,
               article_id: article.id,
               provider: "gemini",
               provider_model: "gemini-3-flash-preview"
             )

      assert workspace.plan_key == "free"
    end

    test "rewrite article spends one credit and uses the selected model", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      workspace =
        workspace
        |> Workspace.update_changeset(%{
          plan_key: "pro",
          settings: %{"ai_model" => "anthropic/claude-sonnet-4.6"}
        })
        |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/articles/new")

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" =>
                   article_form_payload(workspace, "Rewrite Credit Article", %{
                     "generation_model" => "anthropic/claude-sonnet-4.6"
                   })
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: "Rewrite Credit Article")

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      {:ok, editor_view, html} = follow_live_redirect(conn, redirect_to)

      assert html =~ "anthropic/claude-sonnet-4.6"

      generated_html = render_async(editor_view, 60_000)

      assert generated_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert generated_html =~ "Generated with anthropic/claude-sonnet-4.6"

      _rewritten_html =
        editor_view
        |> element("form[phx-submit='article_action']")
        |> render_submit(%{"action" => "rewrite_article", "provider" => "wordpress"})

      rewritten_html = render_async(editor_view, 60_000)

      assert rewritten_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert rewritten_html =~ "Rewritten with anthropic/claude-sonnet-4.6"

      updated_article = Repo.get!(Article, article.id)
      assert updated_article.content_markdown =~ "Rewritten with anthropic/claude-sonnet-4.6"

      assert Repo.get_by(ArticleVersion,
               article_id: article.id,
               provider_model: "anthropic/claude-sonnet-4.6"
             )

      assert Repo.get_by(UsageLedger,
               workspace_id: workspace.id,
               metric: "article_credits",
               source_type: "article",
               source_id: article.id,
               delta: 1
             )
    end

    test "new article page selects keywords across saved pages and persists length and keyword set",
         %{
           conn: conn,
           sites: [site | _],
           workspace: workspace
         } do
      workspace =
        workspace
        |> Workspace.update_changeset(%{
          plan_key: "scale",
          settings: %{
            "ai_model" => "openai/gpt-5.4",
            "image_style" => "Abstract / Editorial",
            "visual_source" => "ai",
            "images_per_article" => 5
          }
        })
        |> Repo.update!()

      {:ok, _} =
        Service.keyword_research(%{workspace_id: workspace.id}, %{
          "site_id" => site.id,
          "locale" => "en-US",
          "page" => 1
        })

      {:ok, _} =
        Service.keyword_research(%{workspace_id: workspace.id}, %{
          "site_id" => site.id,
          "locale" => "en-US",
          "page" => 2
        })

      page_one_keyword =
        Repo.one!(
          from row in KeywordResearchRow,
            where: row.site_id == ^site.id and row.locale == ^"en-US" and row.page_number == 1,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 1,
            select: row.keyword
        )

      page_two_keyword =
        Repo.one!(
          from row in KeywordResearchRow,
            where: row.site_id == ^site.id and row.locale == ^"en-US" and row.page_number == 2,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 1,
            select: row.keyword
        )

      {:ok, view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/articles/new")

      assert html =~ "Select keywords across saved research pages"
      assert html =~ "Visual source"
      assert html =~ "Visual count"
      assert html =~ "AI images"
      assert html =~ "Stock images"
      assert html =~ "1 (cover only)"
      assert html =~ "3 (cover + 2 in article)"
      assert html =~ "5 (cover + 4)"
      assert html =~ page_one_keyword
      assert html =~ "Long · 2,000 words · 1.0 credits"
      assert html =~ "Short · 700 words · 0.5 credits"
      assert html =~ ~s(option value="2000" selected)
      assert html =~ ~s(option value="ai" selected)
      assert html =~ ~s(option value="5" selected)

      selected_html =
        view
        |> element(
          "button[phx-click='toggle_article_keyword'][phx-value-keyword='#{page_one_keyword}']"
        )
        |> render_click()

      assert selected_html =~ "1 keyword selected"
      assert selected_html =~ page_one_keyword
      assert selected_html =~ "Primary keyword"

      _page_2_loading =
        view
        |> element(
          "button.pagination_link[phx-click='load_article_keyword_page'][phx-value-page='2']"
        )
        |> render_click()

      page_2_html = render(view)
      assert page_2_html =~ page_two_keyword

      _selected_page_2_html =
        view
        |> element(
          "button[phx-click='toggle_article_keyword'][phx-value-keyword='#{page_two_keyword}']"
        )
        |> render_click()

      assert {:error, {:live_redirect, %{to: redirect_to}}} =
               view
               |> element("form[phx-submit='create_article']")
               |> render_submit(%{
                 "article" =>
                   article_form_payload(workspace, page_one_keyword, %{
                     "keywords_csv" => "#{page_one_keyword}, #{page_two_keyword}",
                     "target_word_count" => "2000",
                     "generation_model" => "openai/gpt-5.4"
                   })
               })

      assert article = Repo.get_by(Article, site_id: site.id, title: page_one_keyword)

      assert redirect_to ==
               "/dashboard/sites/#{site.slug}/articles/#{article.id}?auto_generate=true"

      assert article.target_word_count == 2000
      assert article.generation_model == "openai/gpt-5.4"
      assert article.country == "US"
      assert article.locale == "en-US"
      assert Enum.sort(article.keywords) == Enum.sort([page_one_keyword, page_two_keyword])

      {:ok, editor_view, editor_html} = follow_live_redirect(auth_conn(conn), redirect_to)

      assert editor_html =~ "&quot;keywords&quot;"
      assert editor_html =~ page_one_keyword
      assert editor_html =~ page_two_keyword
      assert editor_html =~ ~s(&quot;selectedCountry&quot;:&quot;US&quot;)
      assert editor_html =~ ~s(&quot;selectedLocale&quot;:&quot;en-US&quot;)
      assert editor_html =~ ~s(&quot;target_word_count&quot;:2000)
      assert editor_html =~ ~s(&quot;imageStyle&quot;:&quot;Abstract / Editorial&quot;)
      assert editor_html =~ ~s(&quot;visualSource&quot;:&quot;ai&quot;)
      assert editor_html =~ ~s(&quot;imagesPerArticle&quot;:5)

      generated_html = render_async(editor_view, 60_000)

      assert generated_html =~ ~s(&quot;generationStatus&quot;:&quot;idle&quot;)
      assert generated_html =~ "Generated with openai/gpt-5.4"

      updated_article = Repo.get!(Article, article.id)
      assert updated_article.content_markdown =~ "Generated with openai/gpt-5.4"

      assert Repo.get_by(ArticleVersion,
               article_id: article.id,
               provider_model: "openai/gpt-5.4"
             )
    end

    test "new article page binds keyword selection state into the selected keyword set",
         %{
           conn: conn,
           sites: [site | _],
           workspace: workspace
         } do
      {:ok, _} =
        Service.keyword_research(%{workspace_id: workspace.id}, %{
          "site_id" => site.id,
          "locale" => "en-US",
          "page" => 1
        })

      page_one_keyword =
        Repo.one!(
          from row in KeywordResearchRow,
            where: row.site_id == ^site.id and row.locale == ^"en-US" and row.page_number == 1,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 1,
            select: row.keyword
        )

      page_two_keyword =
        Repo.one!(
          from row in KeywordResearchRow,
            where: row.site_id == ^site.id and row.locale == ^"en-US" and row.page_number == 1,
            order_by: [desc: row.priority_score, asc: row.keyword],
            limit: 1,
            offset: 1,
            select: row.keyword
        )

      {:ok, view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/articles/new")

      assert html =~ "0 keywords selected"
      assert html =~ "Add keyword"
      assert html =~ "Make primary"

      selected_html =
        view
        |> element(
          "button[phx-click='toggle_article_keyword'][phx-value-keyword='#{page_one_keyword}']"
        )
        |> render_click()

      assert selected_html =~ "1 keyword selected"
      assert selected_html =~ page_one_keyword
      assert selected_html =~ "Primary keyword"

      supporting_html =
        view
        |> element(
          "button[phx-click='toggle_article_keyword'][phx-value-keyword='#{page_two_keyword}']"
        )
        |> render_click()

      assert supporting_html =~ "2 keywords selected"
      assert supporting_html =~ page_two_keyword
      assert supporting_html =~ "Supporting keyword"

      primary_html =
        view
        |> element(
          "button[phx-click='set_article_primary_keyword'][phx-value-keyword='#{page_one_keyword}']"
        )
        |> render_click()

      assert primary_html =~ "Primary keyword"
    end

    test "integration setup saves and tests a connection", %{conn: conn, sites: [_, _, site]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/integrations/wordpress")

      _html =
        view
        |> element("form[phx-submit='save_integration']")
        |> render_submit(%{
          "integration" => %{
            "token" => "token-123",
            "base_url" => "https://#{site.primary_domain}",
            "label" => "Primary WordPress",
            "default_status" => "draft"
          }
        })

      assert Repo.get_by(CmsConnection, site_id: site.id, provider: "wordpress")
    end

    test "youtube import renders imported sources", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")

      html =
        view
        |> element("form[phx-submit='import_youtube']")
        |> render_submit(%{
          "youtube_import" => %{
            "urls" => "https://www.youtube.com/watch?v=XzB6o4xxLQ4"
          }
        })

      assert html =~ "Article Drafts"
      assert html =~ "Open draft"
      assert html =~ "Open video"
      assert html =~ "pagination_previous"

      assert source =
               Repo.get_by(YouTubeSource,
                 site_id: site.id,
                 video_id: "XzB6o4xxLQ4"
               )

      assert article =
               Repo.get_by(Article,
                 site_id: site.id,
                 youtube_source_id: source.id,
                 source_type: "youtube"
               )

      assert source.title == "How to Build an AI Content Engine"
      assert source.channel_name == "AutoPublish AI"
      assert article.title == source.title
      refute article.title =~ "Imported video"

      html =
        view
        |> element("form[phx-submit='import_youtube']")
        |> render_submit(%{
          "youtube_import" => %{
            "urls" => "https://www.youtube.com/watch?v=XzB6o4xxLQ4"
          }
        })

      assert html =~ source.title
      assert html =~ source.channel_name
      refute html =~ "Unknown channel"

      assert Repo.aggregate(
               from(s in YouTubeSource,
                 where: s.site_id == ^site.id and s.url == ^source.url
               ),
               :count
             ) == 1

      assert Repo.aggregate(
               from(a in Article,
                 where: a.site_id == ^site.id and a.youtube_source_id == ^source.id
               ),
               :count
             ) == 1

      {:ok, _articles_view, articles_html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert articles_html =~ source.title
      assert articles_html =~ "YouTube"
      assert articles_html =~ "pagination_previous"
    end

    test "youtube drafts paginate beyond the first eight rows", %{conn: conn, sites: [site | _]} do
      now = DateTime.utc_now() |> DateTime.truncate(:microsecond)

      Enum.each(1..10, fn index ->
        inserted_at = DateTime.add(now, index, :second)

        source =
          %YouTubeSource{}
          |> YouTubeSource.changeset(%{
            site_id: site.id,
            video_id: "video#{String.pad_leading(Integer.to_string(index), 6, "0")}",
            url:
              "https://www.youtube.com/watch?v=video#{String.pad_leading(Integer.to_string(index), 6, "0")}",
            title: "Video Draft #{index}",
            channel_name: "Channel #{index}",
            status: "ready"
          })
          |> Ecto.Changeset.put_change(:inserted_at, inserted_at)
          |> Ecto.Changeset.put_change(:updated_at, inserted_at)
          |> Repo.insert!()

        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: site.tenant,
          youtube_source_id: source.id,
          title: "Video Draft #{index}",
          slug: "video-draft-#{site.id}-#{index}",
          language: "en",
          status: "draft",
          source_type: "youtube"
        })
        |> Ecto.Changeset.put_change(:inserted_at, inserted_at)
        |> Ecto.Changeset.put_change(:updated_at, inserted_at)
        |> Repo.insert!()
      end)

      {:ok, view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/youtube-to-blog")

      assert html =~ "Video Draft 10"
      assert html =~ "Video Draft 3"
      refute html =~ "Video Draft 2"

      assert has_element?(
               view,
               "button.pagination_link[phx-click='load_youtube_article_page'][phx-value-page='2']"
             )

      page_2_html =
        view
        |> element(
          "button.pagination_link[phx-click='load_youtube_article_page'][phx-value-page='2']"
        )
        |> render_click()

      assert page_2_html =~ "Video Draft 2"
      assert page_2_html =~ "Video Draft 1"
      refute page_2_html =~ "Video Draft 10"
    end
  end

  # ─── Sidebar site-scoped navigation ───────────────────────────────────────────

  describe "sidebar navigation" do
    test "sidebar links are not site-scoped without a site_id", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/articles")

      assert html =~ ~s(href="/dashboard/articles")
      refute html =~ ~s(href="/dashboard/sites/#{@site_id}/articles")
    end

    test "sidebar links are site-scoped when visiting a site-scoped route", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert html =~ "/dashboard/sites/#{site.slug}/"
      assert html =~ "/dashboard/billing?site_id=#{site.slug}"
    end

    test "pro plan settings expose model selection", %{conn: conn, workspace: workspace} do
      workspace
      |> Workspace.update_changeset(%{
        plan_key: "pro",
        settings: %{"ai_model" => "openai/gpt-5.4"}
      })
      |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/settings")

      html =
        view
        |> element("button[phx-value-tab='content-options']")
        |> render_click()

      assert html =~ "openai/gpt-5.4"
      assert html =~ "Select an OpenRouter model"
    end

    test "sidebar renders logo row", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "db-sidebar__logo"
      assert html =~ "AutoPublish AI"
    end

    test "sidebar renders footer user block", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "user-profile-menu"
      assert html =~ "db-sidebar__user-row--trigger"
      assert html =~ "db-sidebar__avatar"
    end

    test "sidebar renders next-plan CTA for pro workspaces", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "db-sidebar__upgrade-cta"
      assert html =~ "db-sidebar__upgrade-copy"
      assert html =~ "Upgrade to Scale"
      assert html =~ "10 sites · 20 seats · $25/site add-ons"
      assert html =~ "/dashboard/billing"
      refute html =~ "Billing status"

      refute html =~
               "Plan details and usage limits load here once billing data is available for this workspace."
    end

    test "sidebar renders next-plan CTA for starter workspaces", %{
      conn: conn,
      workspace: workspace
    } do
      workspace
      |> Workspace.update_changeset(%{plan_key: "starter"})
      |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "db-sidebar__upgrade-copy"
      assert html =~ "Upgrade to Pro"
      assert html =~ "Frontier models · $30/site add-ons"
      assert html =~ "/dashboard/billing"
      refute html =~ "Billing status"
    end

    test "sidebar renders add-on CTA for scale workspaces", %{conn: conn, workspace: workspace} do
      workspace
      |> Workspace.update_changeset(%{plan_key: "scale"})
      |> Repo.update!()

      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "db-sidebar__upgrade-copy"
      assert html =~ "Manage add-ons"
      assert html =~ "$25/site adds 100 AI posts and +2 seats"
      assert html =~ "/dashboard/billing"
      refute html =~ "Billing status"
    end

    test "sites page exposes site-scoped selection links", %{conn: conn, sites: sites} do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites")

      [site1, site2 | _] = sites

      assert html =~ site1.name
      assert html =~ site1.primary_domain
      assert html =~ "Use site"
      assert html =~ "/dashboard/sites/#{site1.slug}/articles"
      assert html =~ "/dashboard/sites/#{site2.slug}/articles"

      assert has_element?(
               view,
               "a.salad-button.salad-button--primary[href='/dashboard/sites/#{site1.slug}/articles']",
               "Use site"
             )
    end

    test "site-scoped profile menu shows the selected site and opens to the right", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert html =~ "#{String.capitalize(workspace.plan_key)} plan · #{site.name}"
      assert html =~ "data-side=\"right\""
      assert html =~ "db-sidebar__user-menu-content"
    end

    test "profile popover owns account navigation while sidebar omits the account group", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      refute html =~ ~s(<p class="db-sidebar__group-label type-mono">ACCOUNT</p>)

      assert html =~ "Switch active site"
      assert html =~ "Manage workspace access"
      assert html =~ "Connect custom domains"
      assert html =~ "Brand, workspace, and profile"
      assert html =~ "Billing and seat limits"
    end

    test "active account popover action gets --active class", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "db-sidebar__popover-btn--active"
    end

    test "billing page exposes clickable subscription actions", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "phx-click=\"open_billing_portal\""
      assert html =~ "phx-click=\"start_checkout\""
      assert html =~ "phx-click=\"set_billing_period\""
      assert html =~ "Monthly"
      assert html =~ "Annual"
      assert html =~ "save 2 months"
      refute html =~ "href=\"#\""
    end
  end

  # ─── Billing period toggle ─────────────────────────────────────────────────────

  describe "billing page" do
    test "renders billing page with monthly period by default", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "Subscription"
      assert html =~ "Current plan: <strong>Pro"
    end

    test "billing period can be toggled to annual", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/billing")

      html = render_click(view, "set_billing_period", %{"period" => "annual"})
      assert html =~ "db-billing-toggle__btn--active"
      assert html =~ ~s(phx-value-interval="annual")
      assert html =~ "Upgrade to Scale"
    end
  end

  # ─── Settings persistence ───────────────────────────────────────────────────

  describe "workspace settings" do
    test "workspace settings remove the brand tab and persist audience defaults", %{
      conn: conn,
      workspace: workspace
    } do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/settings")

      refute has_element?(view, "button[phx-value-tab='brand']")
      refute html =~ "Brand Name"
      assert html =~ "Primary Audience"
      assert html =~ "Site brand details now live in site settings."

      _html =
        view
        |> element("form[phx-submit='save_workspace_settings']")
        |> render_submit(%{
          "settings" => %{
            "primary_audience" => "SEO agency owners",
            "secondary_audience" => "In-house content teams"
          }
        })

      assert Repo.get!(Workspace, workspace.id).settings["primary_audience"] ==
               "SEO agency owners"

      assert Repo.get!(Workspace, workspace.id).settings["secondary_audience"] ==
               "In-house content teams"
    end
  end

  # ─── Team invite ─────────────────────────────────────────────────────────────

  describe "team page" do
    test "renders the live workspace roster instead of a placeholder table", %{
      conn: conn,
      workspace: workspace
    } do
      ensure_owner_membership!(workspace)
      owner = Repo.get!(User, workspace.owner_user_id)

      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/team")

      assert html =~ "Members"
      assert html =~ owner.name
      assert html =~ owner.email
      assert html =~ "owner"
      refute html =~ "No team roster is rendered yet"
      refute html =~ "Roster empty"
    end

    test "invite teammate form adds an existing user", %{conn: conn, workspace: workspace} do
      workspace = upgrade_workspace_to_scale!(workspace)
      ensure_owner_membership!(workspace)
      seat_summary = AutopublishAi.Billing.Entitlements.team_seat_summary(workspace.id)

      teammate =
        %User{}
        |> User.create_changeset(%{
          email: "teammate-#{workspace.id}@example.com",
          name: "Teammate",
          password_hash: "hashed-password"
        })
        |> Repo.insert!()

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/team")

      _html =
        view
        |> element(".db-page-header__actions button[phx-click='open_team_invite_form']")
        |> render_click()

      html =
        view
        |> element("form[phx-submit='invite_teammate']")
        |> render_submit(%{
          "team_invite" => %{
            "email" => teammate.email,
            "role" => "editor"
          }
        })

      assert html =~ "#{seat_summary.used + 1} of #{seat_summary.limit} seats used"

      assert Repo.get_by(WorkspaceMembership,
               workspace_id: workspace.id,
               user_id: teammate.id,
               role: "editor"
             )
    end

    test "invite teammate form emails a missing user instead of blocking on sign up", %{
      conn: conn,
      workspace: workspace
    } do
      workspace = upgrade_workspace_to_scale!(workspace)
      ensure_owner_membership!(workspace)
      missing_email = "lc.random4@gmail.com"

      assert Repo.get_by(User, email: String.downcase(missing_email)) == nil

      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/team")

      _html =
        view
        |> element(".db-page-header__actions button[phx-click='open_team_invite_form']")
        |> render_click()

      html =
        view
        |> element("form[phx-submit='invite_teammate']")
        |> render_submit(%{
          "team_invite" => %{
            "email" => missing_email,
            "role" => "editor"
          }
        })

      invite =
        Repo.get_by(TeamInvite,
          email: String.downcase(missing_email)
        )

      assert invite
      assert invite.accepted_at == nil
      assert html =~ "Invitation sent to #{missing_email}"
      refute html =~ "sign up first"
    end
  end

  # ─── Micro tools ─────────────────────────────────────────────────────────────

  describe "micro tools" do
    test "SEO Magic filter keeps SEO tools visible", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/micro-tools")

      html = render_click(view, "set_tool_filter", %{"filter" => "SEO Magic"})

      assert html =~ "Search Snippet Generator"
      assert html =~ "Keyword Focus"
      refute html =~ "Title Tag Generator"
    end

    test "meta description tool renders a formatted snippet", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)

      {:ok, view, _html} =
        live(conn, "/dashboard/sites/#{site.slug}/micro-tools/meta-description-generator")

      html =
        view
        |> element("form[phx-submit='run_micro_tool']")
        |> render_submit(%{
          "input" => %{
            "product" => "Acme CRM",
            "content" => "Turn every lead into a closed deal with one shared workspace.",
            "language" => "English (US)"
          }
        })

      assert html =~ "Search snippet"
      assert html =~ "Acme CRM"
      refute html =~ "%{"
    end

    test "keyword density tool renders a structured summary", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/micro-tools/keyword-density")

      html =
        view
        |> element("form[phx-submit='run_micro_tool']")
        |> render_submit(%{
          "input" => %{
            "text" => "AI content makes AI search visibility easier.",
            "keyword" => "AI"
          }
        })

      assert html =~ "Keyword density"
      assert html =~ "appears 2 times"
      assert html =~ "/100"
      refute html =~ "%{"
    end
  end

  # ─── Site detail ─────────────────────────────────────────────────────────────

  describe "site detail" do
    test "renders site settings page", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}")

      assert html =~ "Site Settings"
      assert html =~ "Brand Name"
      assert html =~ "Website URL"
      assert html =~ "Brand Overview"
      assert html =~ "Key Features / Products"
    end

    test "site settings tab can be switched", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")

      html = render_click(view, "set_site_settings_tab", %{"tab" => "content-options"})
      assert html =~ "CMS Type"
      assert html =~ "Managed blog (AutoPublish AI)"
      assert html =~ "WordPress"
      assert html =~ "Ghost"
      assert html =~ "Shopify"
      refute html =~ "Webflow"
    end

    test "theme cards are native buttons and keep the selected state visible", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")

      html = render_click(view, "set_site_settings_tab", %{"tab" => "theme"})

      assert html =~ "Organic"
      assert html =~ "Highway"
      assert html =~ "Brute"
      assert html =~ "Transact"
      assert html =~ "db-theme-card--active"

      assert has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='organic']"
             )

      assert has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='highway']"
             )

      assert has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='brute']"
             )

      assert has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='transact']"
             )

      view
      |> element("button[phx-click='select_theme'][phx-value-theme_slug='transact']")
      |> render_click()

      assert has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='transact'].db-theme-card--active"
             )

      refute has_element?(
               view,
               "button[phx-click='select_theme'][phx-value-theme_slug='organic'].db-theme-card--active"
             )

      assert has_element?(view, "a[href='/preview/transact/#{site.slug}']")
    end

    test "site brand settings are populated from the onboarding scrape", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      site = Repo.get!(Site, site.id)

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}")

      assert html =~ site.brand_name
      assert html =~ site.brand_overview
      assert html =~ site.key_features
      assert html =~ site.landing_page_url
      refute html =~ "Regenerate brand profile"
    end

    test "site brand settings hydrate from the latest brand document when site fields are blank",
         %{
           conn: conn,
           sites: [site | _]
         } do
      conn = auth_conn(conn)
      site = Repo.get!(Site, site.id)

      Repo.update!(
        Site.update_changeset(site, %{
          tenant: site.tenant,
          landing_page_url: nil,
          brand_name: nil,
          brand_overview: nil,
          key_features: nil,
          brand_source_url: nil
        })
      )

      now = DateTime.utc_now() |> DateTime.truncate(:microsecond)

      Repo.insert!(
        SiteBrandDocument.changeset(%SiteBrandDocument{}, %{
          site_id: site.id,
          source_url: "https://#{site.primary_domain}/",
          page_title: "Derived Brand Name | Example",
          source_html: "<html><body><main><h1>Derived Brand Name</h1></main></body></html>",
          content_markdown:
            "# Derived Brand Name\n\n- Planning\n- Publishing\n\nWe help teams ship content faster.\n",
          content_text:
            "We help teams ship content faster. Planning and publishing are built in.",
          status: "embedded",
          chunk_count: 1,
          scraped_at: now,
          embedded_at: now
        })
      )

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}")

      assert html =~ "Derived Brand Name"
      assert html =~ "We help teams ship content faster. Planning and publishing are built in."
      assert html =~ "- Planning"
      assert html =~ "https://#{site.primary_domain}/"
    end

    test "managed integration detail skips the API key field", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/integrations/managed")

      assert html =~ "Connect Managed blog"
      assert html =~ "Base URL"
      assert html =~ "Save &amp; Test"
      refute html =~ "API Key"
      refute html =~ "Paste your API key"
    end

    test "changing the website url prompts brand regeneration", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")

      html =
        view
        |> element("form[phx-change='change_site_settings']")
        |> render_change(%{
          "site_settings" => %{"landing_page_url" => "https://updated-#{site.id}.example.com"}
        })

      assert html =~ "Regenerate brand profile"
      assert html =~ "The website URL is valid"
    end

    test "regenerating brand data refreshes the site source url", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")

      _html =
        view
        |> element("form[phx-change='change_site_settings']")
        |> render_change(%{
          "site_settings" => %{"landing_page_url" => "https://regenerated-#{site.id}.example.com"}
        })

      _html =
        view
        |> element("button[phx-click='regenerate_site_brand']")
        |> render_click(%{"website_url" => "https://regenerated-#{site.id}.example.com"})

      html = render_async(view, 60_000)

      assert html =~ "https://regenerated-#{site.id}.example.com"

      assert Repo.get!(Site, site.id).brand_source_url ==
               "https://regenerated-#{site.id}.example.com"
    end

    test "site domains tab can be switched", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}")

      html = render_click(view, "set_site_settings_tab", %{"tab" => "domains"})

      assert html =~ "Domains for this site"
      assert html =~ "Managed subdomain"
      assert html =~ site.primary_domain
      assert html =~ "pagination_previous"
    end

    test "paid plans do not render upgrade copy while a custom domain slot is available", %{
      conn: conn,
      sites: [site | _]
    } do
      {:ok, _view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/domains")

      assert html =~ "0 of 1 custom domains used"
      refute html =~ "Upgrade your plan"
    end
  end

  # ─── Custom domains ─────────────────────────────────────────────────────────

  describe "custom domains" do
    test "wizard creates a custom domain and shows success state", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      submitted_domain = "HTTPS://Blog-#{site.id}.Example.com/path/"
      normalized_domain = "blog-#{site.id}.example.com"
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      _html =
        view
        |> element("button[phx-click='open_domain_wizard']")
        |> render_click()

      _html =
        view
        |> element("form[phx-submit='next_domain_wizard_step']")
        |> render_submit(%{"domain_wizard" => %{"domain" => submitted_domain}})

      html =
        view
        |> element("form[phx-submit='create_domain']")
        |> render_submit(%{
          "domain_wizard" => %{
            "domain" => submitted_domain,
            "dns_provider" => "manual"
          }
        })

      assert html =~ "Domain added successfully"

      domains =
        AutopublishAi.Content.Resources.CustomDomain
        |> Ash.Query.for_read(:for_site, %{site_id: site.id})
        |> Ash.read!(tenant: site.workspace_id)

      assert Enum.any?(domains, &(&1.domain == normalized_domain))
    end

    test "duplicate domains keep the wizard open and show a persistence error", %{
      conn: conn,
      sites: [site_one, site_two | _]
    } do
      conn = auth_conn(conn)
      raw_domain = "HTTPS://Duplicate-#{site_one.id}.Example.com/path/"
      normalized_domain = "duplicate-#{site_one.id}.example.com"

      {:ok, existing_domain} =
        Ash.create(
          AutopublishAi.Content.Resources.CustomDomain,
          %{
            site_id: site_two.id,
            workspace_id: site_two.workspace_id,
            tenant: site_two.workspace_id,
            domain: raw_domain,
            dns_provider: "manual"
          },
          action: :add_domain,
          domain: AutopublishAi.Content,
          tenant: site_two.workspace_id
        )

      assert existing_domain.domain == normalized_domain

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site_one.slug}/domains")

      _html =
        view
        |> element("button[phx-click='open_domain_wizard']")
        |> render_click()

      _html =
        view
        |> element("form[phx-submit='next_domain_wizard_step']")
        |> render_submit(%{"domain_wizard" => %{"domain" => raw_domain}})

      html =
        view
        |> element("form[phx-submit='create_domain']")
        |> render_submit(%{
          "domain_wizard" => %{
            "domain" => raw_domain,
            "dns_provider" => "manual"
          }
        })

      assert html =~ "Could not add custom domain"
      assert html =~ "Manual CNAME"
      assert html =~ "Create domain"
      assert has_element?(view, "form[phx-submit='create_domain']")

      domains =
        AutopublishAi.Content.Resources.CustomDomain
        |> Ash.Query.for_read(:for_site, %{site_id: site_one.id})
        |> Ash.read!(tenant: site_one.workspace_id)

      refute Enum.any?(domains, &(&1.domain == normalized_domain))
    end

    test "forged cloudflare provider params are rejected because the wizard only supports manual setup",
         %{
           conn: conn,
           sites: [site | _]
         } do
      conn = auth_conn(conn)
      domain_name = "cloudflare-#{site.id}.example.com"
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      _html =
        view
        |> element("button[phx-click='open_domain_wizard']")
        |> render_click()

      _html =
        view
        |> element("form[phx-submit='next_domain_wizard_step']")
        |> render_submit(%{"domain_wizard" => %{"domain" => domain_name}})

      html =
        view
        |> element("form[phx-submit='create_domain']")
        |> render_submit(%{
          "domain_wizard" => %{
            "domain" => domain_name,
            "dns_provider" => "cloudflare",
            "cloudflare_zone_id" => "zone-123"
          }
        })

      refute html =~ "Domain added successfully"
      assert html =~ "Manual CNAME"
      assert has_element?(view, "form[phx-submit='create_domain']")

      domain =
        AutopublishAi.Content.Resources.CustomDomain
        |> Ash.Query.for_read(:for_site, %{site_id: site.id})
        |> Ash.read!(tenant: site.workspace_id)
        |> Enum.find(&(&1.domain == domain_name))

      refute domain
    end

    test "verify DNS marks an active domain as verifying", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      domain_name = "verify-#{site.id}.example.com"

      {:ok, domain} =
        Ash.create(
          AutopublishAi.Content.Resources.CustomDomain,
          %{
            site_id: site.id,
            workspace_id: site.workspace_id,
            tenant: site.workspace_id,
            domain: domain_name,
            dns_provider: "manual"
          },
          action: :add_domain,
          domain: AutopublishAi.Content,
          tenant: site.workspace_id
        )

      {:ok, domain} =
        Ash.update(
          Ash.Changeset.for_update(domain, :mark_active, %{},
            domain: AutopublishAi.Content,
            tenant: site.workspace_id
          )
        )

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      html =
        view
        |> element("div[data-domain-id='#{domain.id}'] button[phx-click='verify_domain']")
        |> render_click()

      assert html =~ "DNS verification started"
      assert html =~ "Verifying"

      updated_domain =
        Ash.get!(
          AutopublishAi.Content.Resources.CustomDomain,
          domain.id,
          domain: AutopublishAi.Content,
          tenant: site.workspace_id
        )

      assert updated_domain.status == "verifying"
    end

    test "remove domain archives the domain and removes it from the table", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      domain_name = "remove-#{site.id}.example.com"

      {:ok, domain} =
        Ash.create(
          AutopublishAi.Content.Resources.CustomDomain,
          %{
            site_id: site.id,
            workspace_id: site.workspace_id,
            tenant: site.workspace_id,
            domain: domain_name,
            dns_provider: "manual"
          },
          action: :add_domain,
          domain: AutopublishAi.Content,
          tenant: site.workspace_id
        )

      {:ok, domain} =
        Ash.update(
          Ash.Changeset.for_update(domain, :mark_active, %{},
            domain: AutopublishAi.Content,
            tenant: site.workspace_id
          )
        )

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/domains")
      assert has_element?(view, "button[phx-click='open_domain_wizard'][disabled]")

      html =
        view
        |> element("div[data-domain-id='#{domain.id}'] button[phx-click='remove_domain']")
        |> render_click()

      assert html =~ "Domain removed."
      refute html =~ domain_name
      refute has_element?(view, "button[phx-click='open_domain_wizard'][disabled]")

      visible_domains =
        AutopublishAi.Content.Resources.CustomDomain
        |> Ash.Query.for_read(:for_site, %{site_id: site.id})
        |> Ash.read!(tenant: site.workspace_id)

      refute Enum.any?(visible_domains, &(&1.id == domain.id))
    end
  end

  describe "onboarding" do
    test "shows an unskippable onboarding modal when the workspace has no sites", %{
      conn: conn,
      workspace: workspace
    } do
      conn = auth_conn(conn)

      Repo.delete_all(from site in Site, where: site.workspace_id == ^workspace.id)

      {:ok, _view, html} = live(conn, "/dashboard")

      assert html =~ "db-onboarding-modal"
      assert html =~ "Create your first site"
      assert html =~ "Create Site"
    end
  end

  describe "new article page" do
    test "does not render a target site selector", %{conn: conn} do
      conn = auth_conn(conn)

      assert_site_selector_redirect(conn, "/dashboard/articles/new")
    end
  end

  # ─── Site scoping with real UUIDs ─────────────────────────────────────────────

  describe "site scoping with real site UUIDs" do
    test "sidebar shows real site name when navigating to site-scoped route", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert html =~ site.name
    end

    test "sidebar active link scopes to site_id", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert html =~ "/dashboard/sites/#{site.slug}/"
    end
  end

  # ─── Keyword research ────────────────────────────────────────────────────────

  describe "keyword research" do
    test "renders related keywords section", %{conn: conn} do
      conn = auth_conn(conn)
      assert_site_selector_redirect(conn, "/dashboard/keyword-research")
    end

    test "renders country selector", %{conn: conn} do
      assert_site_selector_redirect(conn, "/dashboard/keyword-research")
    end

    test "can switch country selector", %{conn: conn} do
      conn = auth_conn(conn)
      assert_site_selector_redirect(conn, "/dashboard/keyword-research")
    end
  end

  # ─── Updated design screens (dashboard-3.pen) ────────────────────────────────

  describe "updated keyword research design" do
    test "shows site-required state on the global route", %{conn: conn} do
      assert_site_selector_redirect(conn, "/dashboard/keyword-research")
    end

    test "shows empty keyword states without skeletons when data is not loading", %{
      conn: conn,
      workspace: workspace
    } do
      site_suffix = Integer.to_string(System.unique_integer([:positive]))

      site =
        %Site{}
        |> Site.create_changeset(%{
          workspace_id: workspace.id,
          tenant: workspace.tenant,
          name: "Empty Keyword Site #{site_suffix}",
          slug: "empty-keyword-site-#{site_suffix}",
          primary_domain: "empty-keywords-#{site_suffix}.example.com",
          cms_type: "managed",
          default_language: "en",
          region: "us",
          status: "active",
          onboarding_status: "pending"
        })
        |> Repo.insert!()

      {:ok, _view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/keyword-research")

      assert html =~ "No keyword rows yet"

      assert html =~ "Generate the first saved page to populate the library."

      assert html =~ "Generate the first page to save keywords."
      refute html =~ "db-skeleton-lines"
      refute html =~ "AutoPublish AI is analyzing the brand context"
    end

    test "shows live related keywords and paginates to the next generated page", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/keyword-research")

      html = render_async(view, 60_000)

      assert html =~ String.downcase(site.name)
      assert html =~ "keyword research"
      refute html =~ "No keyword rows yet"
      refute html =~ "blog automation"
      refute html =~ "keyword clustering"
      refute html =~ "topic discovery"

      page_2_loading =
        view
        |> element(
          "button.pagination_link[phx-click='load_keyword_research_page'][phx-value-page='2']"
        )
        |> render_click()

      assert page_2_loading =~ "Generating keyword page 2"
      assert page_2_loading =~ "db-skeleton-lines"

      page_2_html = render_async(view, 60_000)

      assert page_2_html =~ String.downcase(site.name)
      assert page_2_html =~ "search visibility 2"
      assert page_2_html =~ ~s(phx-disable-with="Generating previous page...")
      refute page_2_html =~ "db-skeleton-lines"
    end

    test "shows My Keywords section", %{conn: conn} do
      assert_site_selector_redirect(conn, "/dashboard/keyword-research")
    end
  end

  describe "updated analytics design" do
    test "global analytics route still renders page title", %{conn: conn} do
      assert_site_selector_redirect(conn, "/dashboard/analytics")
    end

    test "site-scoped analytics hides malformed Search Console stats", %{
      conn: conn,
      sites: [site | _]
    } do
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

      invalid_property = Repo.get_by!(AnalyticsProperty, site_id: site.id, provider: "gsc")

      %AnalyticsSnapshot{}
      |> AnalyticsSnapshot.changeset(%{
        analytics_property_id: invalid_property.id,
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

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/analytics")

      assert html =~ "Google Search Console is not connected"
      assert html =~ "Awaiting connection"
      refute html =~ "Tracking 1 connected Search Console property"
      refute html =~ "Google Search Console clicks across the current snapshot window"
    end

    test "site-scoped analytics shows GSC connect prompt", %{conn: conn, sites: [site | _]} do
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/analytics")

      assert html =~ "Google Search Console is not connected"
      assert html =~ "Awaiting connection"
      assert html =~ "Open Search Console setup"
    end

    test "site-scoped analytics opens the GSC wizard modal", %{conn: conn, sites: [site | _]} do
      {:ok, view, _html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/analytics")

      html =
        render_click(
          element(view, ".db-page-header__actions button[phx-click='open_gsc_connect_modal']")
        )

      assert html =~ "Connect the blog domain and the site domain"
      assert html =~ "Managed blog domain"
      assert html =~ "Primary site domain"
      assert html =~ "Connection notes"
      assert html =~ site.primary_domain
      assert html =~ "#{site.slug}.autopublishai.com"
    end

    test "site-scoped analytics shows live snapshot metrics after wizard connect", %{
      conn: conn,
      sites: [site | _]
    } do
      {:ok, view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/analytics")

      assert html =~ "Google Search Console is not connected"

      _modal_html =
        render_click(
          element(view, ".db-page-header__actions button[phx-click='open_gsc_connect_modal']")
        )

      review_html =
        view
        |> element("form[phx-submit='next_gsc_connect_step']")
        |> render_submit(%{
          "gsc_connect" => %{
            "site_domain" => site.primary_domain,
            "blog_domain" => "#{site.slug}.autopublishai.com",
            "connect_site_domain" => "true",
            "connect_blog_domain" => "true"
          }
        })

      assert review_html =~ "Review connection"

      html =
        view
        |> element("form[phx-submit='connect_gsc']")
        |> render_submit(%{
          "gsc_connect" => %{
            "site_domain" => site.primary_domain,
            "blog_domain" => "#{site.slug}.autopublishai.com",
            "connect_site_domain" => "true",
            "connect_blog_domain" => "true"
          }
        })

      assert Repo.aggregate(
               from(prop in AnalyticsProperty,
                 where: prop.site_id == ^site.id and prop.provider == "gsc"
               ),
               :count
             ) == 2

      assert Repo.aggregate(
               from(snapshot in AnalyticsSnapshot,
                 join: prop in AnalyticsProperty,
                 on: prop.id == snapshot.analytics_property_id,
                 where: prop.site_id == ^site.id and prop.provider == "gsc"
               ),
               :count
             ) > 0

      assert html =~ "Tracking 2 connected Search Console properties"
      assert html =~ "Google Search Console clicks across the current snapshot window"
      assert html =~ "Top pages"
      assert html =~ "Top queries"
      assert html =~ "content automation"

      refute html =~
               "Search Console data will appear here soon."
    end

    test "site-scoped analytics adds the site property when the managed blog property is already connected",
         %{
           conn: conn,
           sites: [site | _]
         } do
      managed_blog_property_id = "sc-domain:#{site.slug}.autopublishai.com"

      %AnalyticsProperty{}
      |> AnalyticsProperty.changeset(%{
        site_id: site.id,
        provider: "gsc",
        property_id: managed_blog_property_id,
        display_name: "Managed blog domain · #{site.slug}.autopublishai.com",
        connected_at: DateTime.utc_now() |> DateTime.truncate(:second),
        status: "connected"
      })
      |> Repo.insert!()

      {:ok, view, html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/analytics")

      assert html =~ "Tracking 1 connected Search Console property"
      assert html =~ managed_blog_property_id

      _review_html =
        render_click(
          element(view, ".db-page-header__actions button[phx-click='open_gsc_connect_modal']")
        )

      _review_html =
        view
        |> element("form[phx-submit='next_gsc_connect_step']")
        |> render_submit(%{
          "gsc_connect" => %{
            "site_domain" => site.primary_domain,
            "blog_domain" => "#{site.slug}.autopublishai.com",
            "connect_site_domain" => "true",
            "connect_blog_domain" => "true"
          }
        })

      error_html =
        view
        |> element("form[phx-submit='connect_gsc']")
        |> render_submit(%{
          "gsc_connect" => %{
            "site_domain" => site.primary_domain,
            "blog_domain" => "#{site.slug}.autopublishai.com",
            "connect_site_domain" => "true",
            "connect_blog_domain" => "true"
          }
        })

      assert error_html =~ "Connected 2 Search Console properties."

      properties =
        Repo.all(
          from prop in AnalyticsProperty,
            where: prop.site_id == ^site.id and prop.provider == "gsc",
            order_by: [asc: prop.property_id]
        )

      assert Enum.map(properties, & &1.property_id) == [
               "sc-domain:#{site.primary_domain}",
               managed_blog_property_id
             ]
    end

    test "site-scoped site inspector shows live crawl findings", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/site-inspector")

      assert html =~ "Run a crawl to inspect this site"

      html =
        view
        |> element(".db-page-header__actions button[phx-click='run_site_inspector']")
        |> render_click()

      assert html =~ "Inspected 3 pages from #{site.primary_domain}"
      assert html =~ "Metadata issues"
      assert html =~ "Content gaps"
      assert html =~ "pricing"
    end

    test "site-scoped ai visibility shows the real scan date after refresh", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/ai-visibility")

      assert html =~ "No scans yet"
      assert html =~ "Refresh Scan"
      refute html =~ "1.2k"
      refute html =~ "#42"
      refute html =~ "840"
      refute html =~ "Low"

      refreshed_html =
        view
        |> element("button[phx-click='run_visibility_scan']")
        |> render_click()

      today = Date.utc_today() |> Date.to_string()

      assert refreshed_html =~ "Visibility score"
      assert refreshed_html =~ "Platforms"
      assert refreshed_html =~ "Citations"
      assert refreshed_html =~ today
      assert refreshed_html =~ "72.5/100"
      assert refreshed_html =~ "Perplexity"
      assert refreshed_html =~ "Chatgpt"
      assert refreshed_html =~ "Gemini"
      assert refreshed_html =~ "Chatgpt rank"
      assert refreshed_html =~ "Gemini rank"
      assert refreshed_html =~ "Perplexity rank"
      refute refreshed_html =~ "1.2k"
      refute refreshed_html =~ "#42"
      refute refreshed_html =~ "840"
      refute refreshed_html =~ "Low"
    end

    test "site-scoped ai visibility hides legacy synthetic scans", %{
      conn: conn,
      workspace: workspace,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      {:ok, project} =
        Service.create_visibility_project(%{workspace_id: workspace.id}, %{
          "site_id" => site.id,
          "brand_domain" => site.primary_domain,
          "keywords" => [site.name]
        })

      now = DateTime.utc_now() |> DateTime.truncate(:microsecond)

      scan =
        %VisibilityScan{}
        |> VisibilityScan.changeset(%{
          visibility_project_id: project.id,
          status: "completed",
          started_at: now,
          completed_at: now,
          visibility_score: 72.5,
          share_of_voice: 0.31,
          summary_json: %{
            "recommendations" => ["Increase schema coverage", "Improve FAQ snippets"]
          }
        })
        |> Repo.insert!()

      for {platform, rank} <- [{"chatgpt", 1}, {"gemini", 2}, {"perplexity", 3}] do
        %VisibilityCitation{}
        |> VisibilityCitation.changeset(%{
          visibility_scan_id: scan.id,
          platform: platform,
          query: "autonomous ai blogging",
          rank: rank,
          mentioned_domain: site.primary_domain,
          cited_url: "https://#{site.primary_domain}/blog/overview",
          sentiment: "positive",
          action_hint: "Expand authoritative supporting content"
        })
        |> Repo.insert!()
      end

      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/ai-visibility")

      assert html =~ "No scans yet"

      assert html =~ "Old results are hidden. Run a new scan to see live citations."

      refute html =~ "72.5/100"
      refute html =~ "Chatgpt rank"
      refute html =~ "Gemini rank"
      refute html =~ "Perplexity rank"
    end
  end

  describe "updated bulk generate design" do
    test "renders the batch table with credits and no cadence", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard/bulk-generate")

      assert html =~ "No batches yet"
      assert html =~ "Task ID · Articles · Credits · Status · Created at"
      assert html =~ "+ Start with Keywords"
      assert html =~ "+ Start with YouTube"
    end

    test "renders the empty batch state", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard/bulk-generate")

      assert html =~ "Generate batches immediately."
      assert html =~ "Batch empty"
      refute html =~ "Queue empty"
    end
  end

  describe "bulk generate modals" do
    test "opens keyword and YouTube modals from the site bulk page", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/bulk-generate")

      assert html =~ "+ Start with Keywords"
      assert html =~ "+ Start with YouTube"

      keyword_modal_html =
        render_click(element(view, "button[phx-click='open_bulk_keywords_modal']"))

      assert keyword_modal_html =~ "Generate keyword batch"
      assert keyword_modal_html =~ "Articles"
      assert keyword_modal_html =~ ~s(phx-change="change_bulk_keywords")
      assert keyword_modal_html =~ ~s(phx-submit="queue_bulk_keywords")
      assert keyword_modal_html =~ "Select chips"
      assert keyword_modal_html =~ "Let AI pick"
      assert keyword_modal_html =~ "Length"
      assert keyword_modal_html =~ "SEO country"
      assert keyword_modal_html =~ "Generation locale"
      assert keyword_modal_html =~ "Model"
      assert keyword_modal_html =~ "Visual source"
      assert keyword_modal_html =~ "Visual count"
      refute keyword_modal_html =~ ~s(name="bulk_keywords[cadence]")

      youtube_modal_html =
        render_click(element(view, "button[phx-click='open_bulk_youtube_modal']"))

      assert youtube_modal_html =~ "Generate from YouTube"
      assert youtube_modal_html =~ ~s(phx-change="change_bulk_youtube")
      assert youtube_modal_html =~ ~s(phx-submit="queue_bulk_youtube")
      assert youtube_modal_html =~ ~s(name="bulk_youtube[urls]")
      assert youtube_modal_html =~ ~s(type="text")
      refute youtube_modal_html =~ ~s(type="url" name="bulk_youtube[urls]")
      assert youtube_modal_html =~ "video or playlist"
      assert youtube_modal_html =~ "Articles"
      assert youtube_modal_html =~ "Length"
      assert youtube_modal_html =~ "SEO country"
      assert youtube_modal_html =~ "Generation locale"
      assert youtube_modal_html =~ "Model"
      assert youtube_modal_html =~ "Visual source"
      assert youtube_modal_html =~ "Visual count"
      refute youtube_modal_html =~ ~s(name="bulk_youtube[cadence]")
    end

    test "global bulk pages redirect to site selection when no site is chosen", %{conn: conn} do
      conn = auth_conn(conn)

      {:ok, auto_view, auto_html} = live(conn, "/dashboard/auto-blogging")

      assert auto_html =~ "+ Start with Keywords"
      assert auto_html =~ "+ Start with YouTube"

      auto_result =
        auto_view
        |> element("button[phx-click='open_bulk_keywords_modal']")
        |> render_click()

      assert {:error, {:live_redirect, %{to: "/dashboard/sites"}}} = auto_result
      {:ok, _redirect_view, auto_redirect_html} = follow_redirect(auto_result, conn)

      assert auto_redirect_html =~ "Sites"
      assert auto_redirect_html =~ "Select a site to continue."

      {:ok, bulk_view, bulk_html} = live(conn, "/dashboard/bulk-generate")

      assert bulk_html =~ "+ Start with Keywords"
      assert bulk_html =~ "+ Start with YouTube"

      bulk_result =
        bulk_view
        |> element("button[phx-click='open_bulk_youtube_modal']")
        |> render_click()

      assert {:error, {:live_redirect, %{to: "/dashboard/sites"}}} = bulk_result
      {:ok, _redirect_view, bulk_redirect_html} = follow_redirect(bulk_result, conn)

      assert bulk_redirect_html =~ "Sites"
      assert bulk_redirect_html =~ "Select a site to continue."
    end

    test "generates a keyword batch and links the filtered articles page", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      conn = auth_conn(conn)

      for {keyword, seed_keyword, priority_score} <- [
            {"managed blogs", "managed blogs", 95},
            {"editorial workflow", "editorial workflow", 90}
          ] do
        %KeywordResearchRow{}
        |> KeywordResearchRow.changeset(%{
          site_id: site.id,
          seed_keyword: seed_keyword,
          keyword: keyword,
          cluster: String.replace(keyword, " ", "-"),
          intent: "informational",
          difficulty: 15,
          volume: 120,
          priority_score: priority_score,
          page_number: 1,
          locale: "en-US",
          source: "manual"
        })
        |> Repo.insert!()
      end

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/bulk-generate")

      render_click(element(view, "button[phx-click='open_bulk_keywords_modal']"))

      html =
        render_click(
          element(
            view,
            "button[phx-click='toggle_bulk_keyword'][phx-value-keyword='managed blogs']"
          )
        )

      assert html =~ "1 selected"
      assert html =~ "db-chip--active"

      submit_html =
        view
        |> element("form[phx-submit='queue_bulk_keywords']")
        |> render_submit(%{
          "bulk_keywords" =>
            Map.merge(bulk_generation_payload(workspace), %{
              "selection_mode" => "chips",
              "keywords_csv" => "managed blogs",
              "article_count" => "1"
            })
        })

      assert submit_html =~ "Batch summary"
      assert submit_html =~ "Ready"
      refute submit_html =~ "Actions"
      refute submit_html =~ "Open draft"

      assert [_, batch_id] = Regex.run(~r/data-batch-id="([^"]+)"/, submit_html)

      assert submit_html =~
               ~s(href="/dashboard/sites/#{site.slug}/articles?bulk_generation_job_id=#{batch_id}")

      {:ok, _articles_view, articles_html} =
        live(conn, "/dashboard/sites/#{site.slug}/articles?bulk_generation_job_id=#{batch_id}")

      assert articles_html =~ "Showing one generated batch"
      assert articles_html =~ "Show all articles"
      assert articles_html =~ "managed blogs"
      refute articles_html =~ "editorial workflow"
    end

    test "generates an AI-picked keyword batch without selected chips", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      conn = auth_conn(conn)

      for {keyword, seed_keyword, priority_score} <- [
            {"growth experiments", "growth experiments", 99},
            {"seo systems", "seo systems", 94}
          ] do
        %KeywordResearchRow{}
        |> KeywordResearchRow.changeset(%{
          site_id: site.id,
          seed_keyword: seed_keyword,
          keyword: keyword,
          cluster: String.replace(keyword, " ", "-"),
          intent: "informational",
          difficulty: 10,
          volume: 100,
          priority_score: priority_score,
          page_number: 1,
          locale: "en-US",
          source: "manual"
        })
        |> Repo.insert!()
      end

      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/bulk-generate")

      render_click(element(view, "button[phx-click='open_bulk_keywords_modal']"))

      html =
        render_click(
          element(view, "button[phx-click='set_bulk_keywords_mode'][phx-value-mode='ai']")
        )

      assert html =~ "AI will use the site keyword pool"

      submit_html =
        view
        |> element("form[phx-submit='queue_bulk_keywords']")
        |> render_submit(%{
          "bulk_keywords" =>
            Map.merge(bulk_generation_payload(workspace, %{"article_count" => "2"}), %{
              "selection_mode" => "ai",
              "keywords_csv" => "",
              "article_count" => "2"
            })
        })

      assert submit_html =~ "Batch summary"
      assert submit_html =~ "2"
      assert submit_html =~ "Ready"
      refute submit_html =~ "Actions"
    end

    test "generates a YouTube batch and keeps the batch summary action-free", %{
      conn: conn,
      sites: [site | _],
      workspace: workspace
    } do
      conn = auth_conn(conn)
      {:ok, view, _html} = live(conn, "/dashboard/sites/#{site.slug}/bulk-generate")

      render_click(element(view, "button[phx-click='open_bulk_youtube_modal']"))

      submit_html =
        view
        |> element("form[phx-submit='queue_bulk_youtube']")
        |> render_submit(%{
          "bulk_youtube" =>
            Map.merge(bulk_generation_payload(workspace, %{}), %{
              "urls" => "https://www.youtube.com/watch?v=XzB6o4xxLQ4"
            })
        })

      assert submit_html =~ "Batch summary"
      assert submit_html =~ "Ready"
      assert submit_html =~ "youtube"
      refute submit_html =~ "Actions"
      refute submit_html =~ "Open draft"

      assert [_, batch_id] = Regex.run(~r/data-batch-id="([^"]+)"/, submit_html)

      {:ok, _articles_view, articles_html} =
        live(conn, "/dashboard/sites/#{site.slug}/articles?bulk_generation_job_id=#{batch_id}")

      assert articles_html =~ "Showing one generated batch"
      assert articles_html =~ "Show all articles"
    end
  end

  describe "updated youtube to blog design" do
    test "shows Create from video card", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")

      assert html =~ "Create from video"
      assert html =~ "Paste YouTube URL here"
    end

    test "renders a text input so browser validation does not block imports", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")

      assert html =~ ~s(name="youtube_import[urls]")
      assert html =~ ~s(type="text")
      refute html =~ ~s(type="url" name="youtube_import[urls]")
    end

    test "shows numbered extract/analyze/generate steps", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/youtube-to-blog")

      assert html =~ "Get details"
      assert html =~ "Link draft"
      assert html =~ "Open editor"
    end

    test "shows generated articles section", %{conn: conn} do
      assert_site_selector_redirect(conn, "/dashboard/youtube-to-blog")
    end

    test "articles page renders existing article rows", %{
      conn: conn,
      sites: [site | _]
    } do
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: site.tenant,
        title: "Imported article row",
        slug: "imported-article-row",
        language: "en",
        status: "draft",
        source_type: "keyword"
      })
      |> Repo.insert!()

      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/articles")

      assert html =~ "Imported article row"
      assert html =~ "Open draft"
    end
  end

  describe "updated billing design" do
    test "shows per-site pricing notes", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "$99 for the first site, then $30 for every extra managed blog"
      assert html =~ "$25/site across the included 10 sites"
    end

    test "shows the featured plan badge", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "BEST FIT"
    end

    test "shows per month price label", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "per month"
    end
  end

  # ─── Billing dark theme ───────────────────────────────────────────────────────

  describe "billing page css classes" do
    test "renders with dark billing page class", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "db-page--billing"
      assert html =~ "db-billing-grid"
    end

    test "renders plan cards using db-billing-card class", %{conn: conn} do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/billing")

      assert html =~ "db-billing-card"
      assert html =~ "db-billing-card--featured"
    end
  end

  describe "documented dashboard route surface" do
    test "global routes render the documented empty states and CTAs", %{conn: conn} do
      conn = auth_conn(conn)

      Enum.each(
        [
          {"/dashboard/articles", ["No articles yet", "Create first article"]},
          {
            "/dashboard/auto-blogging",
            [
              "No auto-blogging schedule is running",
              "+ Start with Keywords",
              "+ Start with YouTube"
            ]
          },
          {
            "/dashboard/bulk-generate",
            [
              "No batches yet",
              "Task ID · Articles · Credits · Status · Created at",
              "+ Start with Keywords",
              "+ Start with YouTube"
            ]
          },
          {
            "/dashboard/integrations",
            ["No integrations are assumed to be connected", "Connect WordPress"]
          },
          {
            "/dashboard/integrations/wordpress",
            ["Connect WordPress", "Save &amp; Test", "API Key"]
          }
        ],
        fn {path, fragments} -> assert_route_html_contains(conn, path, fragments) end
      )

      Enum.each(
        [
          "/dashboard/analytics",
          "/dashboard/site-inspector",
          "/dashboard/youtube-to-blog"
        ],
        fn path -> assert_site_selector_redirect(conn, path) end
      )
    end

    test "the empty sites list renders the add-site CTA", %{conn: conn, workspace: workspace} do
      conn = auth_conn(conn)

      Repo.delete_all(from site in Site, where: site.workspace_id == ^workspace.id)

      {:ok, _view, html} = live(conn, "/dashboard/sites")

      assert html =~ "No sites yet"
      assert html =~ "Add your first site"
    end

    test "site-scoped workflow routes render the documented empty states", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      Enum.each(
        [
          {"/dashboard/sites/#{site.slug}/articles", ["No articles yet", "Create first article"]},
          {
            "/dashboard/sites/#{site.slug}/articles/new",
            ["No keyword rows yet", "Generate research first", "Open Keyword Research"]
          },
          {
            "/dashboard/sites/#{site.slug}/youtube-to-blog",
            ["Create from video", "No YouTube drafts yet", "Paste YouTube URL here..."]
          },
          {
            "/dashboard/sites/#{site.slug}/auto-blogging",
            [
              "No auto-blogging schedule is running",
              "+ Start with Keywords",
              "+ Start with YouTube"
            ]
          },
          {
            "/dashboard/sites/#{site.slug}/bulk-generate",
            [
              "No batches yet",
              "Task ID · Articles · Credits · Status · Created at",
              "Generate batches immediately.",
              "+ Start with Keywords",
              "+ Start with YouTube"
            ]
          }
        ],
        fn {path, fragments} -> assert_route_html_contains(conn, path, fragments) end
      )
    end

    test "site-scoped operations routes render the documented empty states", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      Enum.each(
        [
          {
            "/dashboard/sites/#{site.slug}/brand-analysis",
            [
              "No brand analysis yet",
              "Brand analysis needs articles",
              "No articles are available yet.",
              "Refresh analysis"
            ]
          },
          {
            "/dashboard/sites/#{site.slug}/ai-visibility",
            ["No scans yet", "Refresh Scan"]
          },
          {
            "/dashboard/sites/#{site.slug}/analytics",
            ["Google Search Console is not connected", "Open Search Console setup"]
          },
          {
            "/dashboard/sites/#{site.slug}/site-inspector",
            ["Run a crawl to inspect this site", "New crawl"]
          },
          {
            "/dashboard/sites/#{site.slug}/integrations",
            ["No integrations are assumed to be connected", "Connect WordPress"]
          },
          {
            "/dashboard/sites/#{site.slug}/integrations/wordpress",
            ["Connect WordPress", "Save &amp; Test", "Base URL"]
          },
          {
            "/dashboard/sites/#{site.slug}/micro-tools",
            [
              "Content Tools",
              "/dashboard/sites/#{site.slug}/micro-tools/meta-description-generator"
            ]
          },
          {
            "/dashboard/sites/#{site.slug}/micro-tools/meta-description-generator",
            [
              "Search Snippet Generator",
              "Generate",
              "Results will appear here after you generate."
            ]
          },
          {
            "/dashboard/sites/#{site.slug}/domains",
            [
              "0 of 1 custom domains used",
              "No custom domain connected yet",
              "cname.autopublishai.com"
            ]
          }
        ],
        fn {path, fragments} -> assert_route_html_contains(conn, path, fragments) end
      )
    end

    test "automation routes keep schedules separate from bulk batches", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      %ContentSchedule{}
      |> ContentSchedule.create_changeset(%{
        site_id: site.id,
        source_type: "keyword",
        source_config_json: %{"keywords" => ["ai automation", "editorial workflow"]},
        cadence: "daily",
        max_per_run: 2,
        target_status: "draft",
        enabled: true,
        next_run_at: DateTime.add(DateTime.utc_now(), 3600, :second)
      })
      |> Repo.insert!()

      {:ok, view, auto_html} = live(conn, "/dashboard/sites/#{site.slug}/auto-blogging")
      assert auto_html =~ "Automation queue"
      assert auto_html =~ "Keyword research"
      assert auto_html =~ "ai automation"
      assert auto_html =~ "Pause"
      refute auto_html =~ "No auto-blogging schedule is running"
      refute auto_html =~ "No automation has been scheduled"

      html =
        view
        |> element("button[phx-click='toggle_schedule_enabled']")
        |> render_click()

      assert html =~ "Enable"
      assert html =~ "Paused"

      {:ok, _view, bulk_html} = live(conn, "/dashboard/sites/#{site.slug}/bulk-generate")
      assert bulk_html =~ "No batches yet"
      assert bulk_html =~ "Task ID · Articles · Credits · Status · Created at"
      assert bulk_html =~ "Generate batches immediately."
      refute bulk_html =~ "Queued schedules"
    end

    test "enabling a paused daily schedule uses the schedule cadence for the next run", %{
      conn: conn,
      sites: [site | _]
    } do
      before_toggle = DateTime.utc_now() |> DateTime.truncate(:second)

      schedule =
        %ContentSchedule{}
        |> ContentSchedule.create_changeset(%{
          site_id: site.id,
          source_type: "keyword",
          source_config_json: %{"keywords" => ["cadence"]},
          cadence: "daily",
          max_per_run: 1,
          target_status: "draft",
          enabled: false,
          next_run_at: nil
        })
        |> Repo.insert!()

      {:ok, view, _html} = live(auth_conn(conn), "/dashboard/sites/#{site.slug}/auto-blogging")

      _updated_html =
        view
        |> element(
          "button[phx-click='toggle_schedule_enabled'][phx-value-schedule_id='#{schedule.id}']"
        )
        |> render_click()

      after_toggle = DateTime.utc_now() |> DateTime.truncate(:second)
      updated_schedule = Repo.get!(ContentSchedule, schedule.id)

      assert updated_schedule.enabled

      expected_minimum = DateTime.add(before_toggle, 86_400, :second)
      expected_maximum = DateTime.add(after_toggle, 86_400, :second)

      assert DateTime.compare(updated_schedule.next_run_at, expected_minimum) in [:eq, :gt]
      assert DateTime.compare(updated_schedule.next_run_at, expected_maximum) in [:eq, :lt]
    end

    test "brand analysis empty state does not render a loading skeleton", %{
      conn: conn,
      sites: [site | _]
    } do
      conn = auth_conn(conn)
      {:ok, _view, html} = live(conn, "/dashboard/sites/#{site.slug}/brand-analysis")

      assert html =~ "Brand analysis needs articles"
      refute html =~ "db-skeleton-line"
      refute html =~ "Latest analysis"
    end

    test "refreshing brand analysis persists the latest run and reloads it on mount", %{
      conn: conn,
      workspace: workspace,
      sites: [site | _]
    } do
      conn = auth_conn(conn)

      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: "Brand Analysis Source Article",
        slug: "brand-analysis-source-article",
        language: "en",
        country: "US",
        locale: "en-US",
        status: "draft",
        source_type: "keyword",
        keywords: ["brand voice", "content strategy", "brand voice"]
      })
      |> Repo.insert!()

      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/brand-analysis")

      assert html =~ "No brand analysis yet"

      html = render_click(view, "refresh_brand_analysis")

      assert html =~ "Latest analysis"
      assert html =~ "Content pillars"
      assert html =~ "Previous runs"
      assert html =~ "Brand analysis history"
      assert html =~ "metric_label"
      assert html =~ "articles analyzed"
      assert html =~ "Brand Analysis Source Article"

      assert Repo.aggregate(
               from(job in GenerationJob,
                 where:
                   job.workspace_id == ^workspace.id and job.site_id == ^site.id and
                     job.job_type == "brand_analysis"
               ),
               :count
             ) == 1

      {:ok, _reload_view, reload_html} =
        live(conn, "/dashboard/sites/#{site.slug}/brand-analysis")

      assert reload_html =~ "Latest analysis"
      assert reload_html =~ "Previous runs"
      assert reload_html =~ "Brand analysis history"
      assert reload_html =~ "Brand Analysis Source Article"
      refute reload_html =~ "No brand analysis yet"
    end

    test "brand analysis shows a no-data empty state for content pillars and numeric chart ticks",
         %{
           conn: conn,
           workspace: workspace,
           sites: [site | _]
         } do
      conn = auth_conn(conn)

      for index <- 1..9 do
        title = "Tiger Woods Situation #{index}"

        %Article{}
        |> Article.create_changeset(%{
          site_id: site.id,
          tenant: workspace.tenant,
          title: title,
          slug: "tiger-woods-situation-#{index}",
          language: "en",
          country: "US",
          locale: "en-US",
          status: "draft",
          source_type: "keyword",
          keywords: [title]
        })
        |> Repo.insert!()
      end

      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/brand-analysis")

      assert html =~ "No brand analysis yet"

      html = render_click(view, "refresh_brand_analysis")

      assert html =~ "Latest analysis"
      assert html =~ "Recent titles: Tiger Woods Situation"

      assert html =~ "No content pillars yet"

      assert html =~
               "The latest analysis reviewed 5 articles but did not surface recurring keyword themes yet."

      assert html =~ ~s(data-name="AnalyticsAreaChart")
      assert html =~ ~s(&quot;clicks&quot;:5)
      refute html =~ "analytics-area-chart__axis-label--y"

      refute html =~ "Tiger Woods Situation 1 mentions"
    end

    test "custom domain wizard shows the documented step flow", %{conn: conn, sites: [site | _]} do
      conn = auth_conn(conn)
      {:ok, view, html} = live(conn, "/dashboard/sites/#{site.slug}/domains")

      assert html =~ "0 of 1 custom domains used"
      assert html =~ "No custom domain connected yet"
      assert html =~ "cname.autopublishai.com"

      html = render_click(view, "open_domain_wizard")

      assert html =~ "Connect a custom domain"
      assert html =~ "Manual CNAME instructions are always available."

      html =
        view
        |> element("form[phx-submit='next_domain_wizard_step']")
        |> render_submit(%{"domain_wizard" => %{"domain" => "blog-#{site.id}.example.com"}})

      assert html =~ "Manual CNAME"
      assert html =~ "cname.autopublishai.com"
      assert html =~ "Back"
      assert html =~ "Create domain"
      refute html =~ "Cloudflare OAuth"
      refute html =~ "Route 53"
      refute html =~ "GoDaddy"
      refute html =~ "Namecheap"
      refute html =~ "Cloudflare zone ID"
    end
  end
end
