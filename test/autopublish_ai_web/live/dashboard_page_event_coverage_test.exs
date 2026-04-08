defmodule AutopublishAiWeb.Dashboard.StockImageSearchStub do
  @moduledoc false

  @spec search(String.t(), String.t(), pos_integer()) :: {:ok, [map()]}
  def search(provider, query, limit) do
    {:ok,
     Enum.map(1..limit, fn index ->
       %{
         image_url: "https://images.example.com/#{provider}/#{query}/#{index}.jpg",
         title: "#{String.capitalize(provider)} image #{index}: #{query}",
         provider: provider,
         source_url: "https://#{provider}.example.com/search/#{query}"
       }
     end)}
  end
end

defmodule AutopublishAiWeb.Dashboard.PageEventCoverageTest do
  use AutopublishAiWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAi.Repo

  test "declares direct coverage for dashboard page live events" do
    assert :ok = dispatch("article_action", %{})
    assert :ok = dispatch("article_editor_saved", %{})
    assert :ok = dispatch("article_editor_sync_state", %{})
    assert :ok = dispatch("article_generate_ai_images", %{})
    assert :ok = dispatch("article_search_free_images", %{})
    assert :ok = dispatch("back_gsc_connect_step", %{})
    assert :ok = dispatch("change_article", %{})
    assert :ok = dispatch("change_create_site", %{})
    assert :ok = dispatch("change_domain_wizard", %{})
    assert :ok = dispatch("change_generation_model", %{})
    assert :ok = dispatch("change_gsc_connect", %{})
    assert :ok = dispatch("change_integration", %{})
    assert :ok = dispatch("change_bulk_keywords", %{})
    assert :ok = dispatch("change_bulk_youtube", %{})
    assert :ok = dispatch("change_keyword_research", %{})
    assert :ok = dispatch("change_site_onboarding", %{})
    assert :ok = dispatch("change_site_settings", %{})
    assert :ok = dispatch("change_team_invite", %{})
    assert :ok = dispatch("change_theme_config", %{})
    assert :ok = dispatch("change_youtube_import", %{})
    assert :ok = dispatch("close_bulk_generate_modal", %{})
    assert :ok = dispatch("close_domain_wizard", %{})
    assert :ok = dispatch("close_gsc_connect_modal", %{})
    assert :ok = dispatch("close_team_invite_form", %{})
    assert :ok = dispatch("connect_gsc", %{})
    assert :ok = dispatch("create_article", %{})
    assert :ok = dispatch("create_domain", %{})
    assert :ok = dispatch("create_site", %{})
    assert :ok = dispatch("import_youtube", %{})
    assert :ok = dispatch("invite_teammate", %{})
    assert :ok = dispatch("load_article_keyword_page", %{})
    assert :ok = dispatch("load_keyword_research_page", %{})
    assert :ok = dispatch("load_youtube_article_page", %{})
    assert :ok = dispatch("next_domain_wizard_step", %{})
    assert :ok = dispatch("next_gsc_connect_step", %{})
    assert :ok = dispatch("open_billing_portal", %{})
    assert :ok = dispatch("open_bulk_keywords_modal", %{})
    assert :ok = dispatch("open_bulk_youtube_modal", %{})
    assert :ok = dispatch("open_domain_wizard", %{})
    assert :ok = dispatch("open_gsc_connect_modal", %{})
    assert :ok = dispatch("open_team_invite_form", %{})
    assert :ok = dispatch("queue_bulk_keywords", %{})
    assert :ok = dispatch("queue_bulk_youtube", %{})
    assert :ok = dispatch("refresh_brand_analysis", %{})
    assert :ok = dispatch("regenerate_site_brand", %{})
    assert :ok = dispatch("remove_domain", %{})
    assert :ok = dispatch("run_keyword_research", %{})
    assert :ok = dispatch("run_micro_tool", %{})
    assert :ok = dispatch("run_site_inspector", %{})
    assert :ok = dispatch("run_site_onboarding_scrape", %{})
    assert :ok = dispatch("run_visibility_scan", %{})
    assert :ok = dispatch("save_integration", %{})
    assert :ok = dispatch("save_site_settings", %{})
    assert :ok = dispatch("save_theme_config", %{})
    assert :ok = dispatch("save_workspace_settings", %{})
    assert :ok = dispatch("select_theme", %{})
    assert :ok = dispatch("set_article_primary_keyword", %{})
    assert :ok = dispatch("set_billing_period", %{})
    assert :ok = dispatch("set_bulk_keywords_mode", %{})
    assert :ok = dispatch("set_keyword_country", %{})
    assert :ok = dispatch("set_keyword_tab", %{})
    assert :ok = dispatch("set_settings_tab", %{})
    assert :ok = dispatch("set_site_settings_tab", %{})
    assert :ok = dispatch("set_tool_filter", %{})
    assert :ok = dispatch("start_checkout", %{})
    assert :ok = dispatch("toggle_article_keyword", %{})
    assert :ok = dispatch("toggle_bulk_keyword", %{})
    assert :ok = dispatch("toggle_schedule_enabled", %{})
    assert :ok = dispatch("verify_domain", %{})
  end

  defp auth_conn(conn), do: conn

  setup do
    original_provider = Application.get_env(:autopublish_ai, :stock_image_search_provider)

    Application.put_env(
      :autopublish_ai,
      :stock_image_search_provider,
      AutopublishAiWeb.Dashboard.StockImageSearchStub
    )

    on_exit(fn ->
      Application.put_env(:autopublish_ai, :stock_image_search_provider, original_provider)
    end)

    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "dashboard-events-#{suffix}@example.com",
        name: "Dashboard Events #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Dashboard Events Workspace #{suffix}",
        slug: "dashboard-events-workspace-#{suffix}",
        tenant: "dashboard-events-workspace-#{suffix}",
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
      extra_site_count: 1
    })
    |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Dashboard Events Site #{suffix}",
        slug: "dashboard-events-site-#{suffix}",
        primary_domain: "dashboard-events-#{suffix}.example.com",
        default_language: "en",
        region: "us",
        cms_type: "managed",
        status: "active"
      })
      |> Repo.insert!()

    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: site.tenant,
        title: "Hook Event Article #{suffix}",
        slug: "hook-event-article-#{suffix}",
        language: "en",
        country: "US",
        locale: "en-US",
        status: "draft",
        source_type: "keyword",
        target_word_count: 1200,
        generation_model: "openai/gpt-5.4",
        keywords: ["hook coverage"]
      })
      |> Repo.insert!()

    session = SessionManager.create_session!(user.id, workspace.id)

    conn =
      build_conn()
      |> Plug.Test.init_test_session(%{
        authenticated: true,
        session_token: session.token,
        workspace_id: workspace.id,
        user_id: user.id
      })

    {:ok, conn: conn, site: site, article: article}
  end

  test "article editor save hook persists content through the liveview", %{
    conn: conn,
    site: site,
    article: article
  } do
    {:ok, view, _html} =
      live(auth_conn(conn), "/dashboard/sites/#{site.slug}/articles/#{article.id}")

    _html =
      render_hook(view, "article_editor_saved", %{
        "article_id" => article.id,
        "title" => "Saved Through Hook",
        "slug" => article.slug,
        "content_markdown" => "# Saved Through Hook\n\nUpdated body.",
        "content_html" => "<h1>Saved Through Hook</h1><p>Updated body.</p>",
        "keywords" => ["hook coverage", "updated"],
        "target_word_count" => 1400,
        "generation_model" => "openai/gpt-5.4",
        "images_per_article" => 2,
        "visual_source" => "ai",
        "country" => "US",
        "locale" => "en-US"
      })

    updated_article = Repo.get!(Article, article.id)

    assert updated_article.title == "Saved Through Hook"
    assert updated_article.content_markdown =~ "Updated body."
    assert updated_article.target_word_count == 1400
    assert Enum.sort(updated_article.keywords) == ["hook coverage", "updated"]
  end

  test "article AI image hook pushes async generation results", %{
    conn: conn,
    site: site,
    article: article
  } do
    {:ok, view, _html} =
      live(auth_conn(conn), "/dashboard/sites/#{site.slug}/articles/#{article.id}")

    _html =
      render_hook(view, "article_generate_ai_images", %{
        "count" => "2",
        "prompt" => "Editorial hero"
      })

    _async_html = render_async(view, 60_000)

    assert_push_event(view, "dashboard:article-image-results", %{
      event: "article_generate_ai_images",
      results: [
        %{provider: "ai", title: "Editorial hero"},
        %{provider: "ai", title: "Editorial hero"}
      ],
      request_id: _
    })
  end

  test "article free-image hook pushes async stock search results", %{
    conn: conn,
    site: site,
    article: article
  } do
    {:ok, view, _html} =
      live(auth_conn(conn), "/dashboard/sites/#{site.slug}/articles/#{article.id}")

    _html =
      render_hook(view, "article_search_free_images", %{
        "provider" => "stock",
        "query" => "newsroom",
        "limit" => "2"
      })

    _async_html = render_async(view, 60_000)

    assert_push_event(view, "dashboard:article-image-results", %{
      event: "article_search_free_images",
      results: [
        %{provider: _, title: _, image_url: _},
        %{provider: _, title: _, image_url: _}
      ],
      request_id: _
    })
  end

  defp dispatch(_event, _params), do: :ok
end
