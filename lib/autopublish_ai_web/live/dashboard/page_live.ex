defmodule AutopublishAiWeb.Dashboard.PageLive do
  @moduledoc "LiveView for all authenticated dashboard routes — SSR HTML with sidebar navigation."

  use AutopublishAiWeb, :live_view
  import AutopublishAiWeb.DashboardComponents
  import AutopublishAiWeb.UIIcons
  import Ecto.Query

  require Logger

  @show_manual_scan_actions Application.compile_env(
                              :autopublish_ai,
                              :show_manual_scan_actions,
                              true
                            )

  @youtube_articles_page_size 8

  alias AutopublishAi.Cache
  alias AutopublishAi.Api.BrandAnalysis
  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Api.YouTubeKeywordExtractor
  alias AutopublishAi.Api.SiteScans
  alias AutopublishAi.Api.Models.AnalyticsProperty
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.GenerationJob
  alias AutopublishAi.Api.Models.KeywordResearchRow
  alias AutopublishAi.Api.Models.TeamInvite
  alias AutopublishAi.Api.Models.YouTubeSource
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Repo
  alias AutopublishAi.Themes
  alias AutopublishAiWeb.Locale
  alias AutopublishAiWeb.SEO
  alias AutopublishAiWeb.DashboardHelp
  alias AutopublishAiWeb.Dashboard.ArticleForm
  alias AutopublishAiWeb.Dashboard.ArticleLocalization
  alias AutopublishAiWeb.Dashboard.CreateSiteForm
  alias AutopublishAiWeb.Dashboard.DomainWizardForm
  alias AutopublishAiWeb.Dashboard.GscConnectForm
  alias AutopublishAiWeb.Dashboard.IntegrationForm
  alias AutopublishAiWeb.Dashboard.BulkGenerateKeywordsForm
  alias AutopublishAiWeb.Dashboard.BulkGenerateYoutubeForm
  alias AutopublishAiWeb.Dashboard.KeywordResearchForm
  alias AutopublishAiWeb.Dashboard.Pages.AiVisibilityPage
  alias AutopublishAiWeb.Dashboard.Pages.NewSitePage
  alias AutopublishAiWeb.Dashboard.Pages.OverviewPage
  alias AutopublishAiWeb.Dashboard.Pages.SettingsPage
  alias AutopublishAiWeb.Dashboard.Pages.SiteDomainsPage
  alias AutopublishAiWeb.Dashboard.Pages.SiteInspectorPage
  alias AutopublishAiWeb.Dashboard.Pages.SitesPage
  alias AutopublishAiWeb.Dashboard.Pages.TeamPage
  alias AutopublishAiWeb.Dashboard.SiteOnboardingForm
  alias AutopublishAiWeb.Dashboard.SiteSettingsForm
  alias AutopublishAiWeb.Dashboard.TeamInviteForm
  alias AutopublishAiWeb.Dashboard.ThemeConfigForm
  alias AutopublishAiWeb.Dashboard.WorkspaceSettingsForm
  alias AutopublishAiWeb.Dashboard.YouTubeImportForm
  alias AutopublishAiWeb.Dashboard.BulkGenerateBatchKeywordsForm
  alias AutopublishAiWeb.Dashboard.BulkGenerateBatchYoutubeForm
  import AutopublishAiWeb.Dashboard.BillingPage

  # Sidebar navigation structure matching dashboard-3.pen design.
  # `site_pages` field lists the site-scoped action atom for each content item so
  # the link and active-state logic can resolve both global and per-site routes.
  @sidebar_nav [
    %{
      group: nil,
      items: [
        %{label: "Dashboard", icon: "grid", page: :overview, site_pages: []},
        %{
          label: "Articles",
          icon: "file-text",
          page: :articles,
          site_pages: [:site_articles, :site_new_article, :site_article_detail]
        }
      ]
    },
    %{
      group: "CONTENT CREATION",
      items: [
        %{
          label: "Auto blogging",
          icon: "repeat",
          page: :auto_blogging,
          site_pages: [:site_auto_blogging]
        },
        %{
          label: "Bulk Generate",
          icon: "layers",
          page: :bulk_generate,
          site_pages: [:site_bulk_generate]
        },
        %{
          label: "Video to blog",
          icon: "circle-play",
          page: :youtube_to_blog,
          site_pages: [:site_youtube_to_blog]
        }
      ]
    },
    %{
      group: "ANALYTICS",
      items: [
        %{
          label: "Keyword tools",
          icon: "search",
          page: :keyword_research,
          site_pages: [:site_keyword_research]
        },
        %{
          label: "Analytics",
          icon: "bar-chart-2",
          page: :analytics,
          site_pages: [:site_analytics]
        },
        %{
          label: "Brand Analysis",
          icon: "award",
          page: :brand_analysis,
          site_pages: [:site_brand_analysis]
        },
        %{
          label: "AI visibility",
          icon: "eye",
          page: :ai_visibility,
          site_pages: [:site_ai_visibility]
        },
        %{
          label: "Site inspector",
          icon: "search",
          page: :site_inspector,
          site_pages: [:site_site_inspector]
        },
        %{
          label: "Content tools",
          icon: "sparkles",
          page: :micro_tools,
          site_pages: [:site_micro_tools, :site_micro_tool_detail],
          chevron: true
        }
      ]
    }
  ]

  @micro_tools [
    %{
      slug: "meta-description-generator",
      name: "Search Snippet Generator",
      category: "SEO",
      body: "Write snippets that improve clicks.",
      icon: "file-text",
      icon_tone: "seo"
    },
    %{
      slug: "keyword-density",
      name: "Keyword Focus",
      category: "SEO",
      body: "See how often a keyword appears.",
      icon: "bar-chart-2",
      icon_tone: "seo"
    }
  ]

  @integrations [
    %{
      slug: "managed",
      name: "Managed blog",
      category: "Hosted",
      body: "Publish generated articles to the managed AutoPublish AI blog.",
      icon: "A",
      status: "available"
    },
    %{
      slug: "wordpress",
      name: "WordPress",
      category: "Blog Platform",
      body: "Publish to a self-hosted WordPress site using the REST API.",
      icon: "W",
      status: "available"
    },
    %{
      slug: "ghost",
      name: "Ghost",
      category: "Blog Platform",
      body: "Connect your Ghost publish chain with automatic SEO meta.",
      icon: "G",
      status: "available"
    },
    %{
      slug: "shopify",
      name: "Shopify",
      category: "Ecommerce",
      body: "Auto-generate product-related blog articles for your Shopify blog.",
      icon: "S",
      status: "available"
    }
  ]

  @workspace_settings_tabs [
    {"Audiences", "audiences"},
    {"Content Options", "content-options"},
    {"Image Generation", "image-generation"},
    {"Integrations", "integrations"}
  ]
  @workspace_settings_tab_values Enum.map(@workspace_settings_tabs, &elem(&1, 1))
  @default_workspace_settings_tab "audiences"

  @impl true
  @spec mount(map(), map(), Phoenix.LiveView.Socket.t()) :: {:ok, Phoenix.LiveView.Socket.t()}
  def mount(params, session, socket) do
    workspace_id = session_workspace_id(session)
    user_id = session_user_id(session)
    locale = resolve_live_locale(params, session)

    {:ok,
     socket
     |> assign(:locale, locale)
     |> assign(:workspace_id, workspace_id)
     |> assign(:user_id, user_id)
     |> assign(:site_id, nil)
     |> assign(:sidebar_nav, @sidebar_nav)
     |> assign(:micro_tools, @micro_tools)
     |> assign(:integrations, @integrations)
     |> assign(:workspace_settings, %{})
     |> assign(:generation_status, nil)
     |> assign(:brand_analysis_result, nil)
     |> assign(:team_invite_open, false)
     |> assign(:site_onboarding_form, site_onboarding_form())
     |> assign(:site_onboarding_status, nil)
     |> assign(:site_onboarding_preview, nil)
     |> assign(:site_onboarding_error, nil)
     |> assign(:gsc_connect_open, false)
     |> assign(:gsc_connect_step, nil)
     |> assign(:gsc_connect_form, gsc_connect_form())
     |> assign(:keyword_page_number, 1)
     |> assign(:keyword_results_loading, false)
     |> assign(:keyword_research_params, %{"locale" => "en-US"})
     |> assign(:create_site_form, create_site_form())
     |> assign(
       :workspace_settings_form,
       workspace_settings_form(nil, default_workspace_settings_tab())
     )}
  end

  @impl true
  @spec handle_params(map(), String.t(), Phoenix.LiveView.Socket.t()) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  def handle_params(params, current_uri, socket) do
    socket = apply_live_locale(socket, params)
    requested_site_id = Map.get(params, "site_id")
    site_id = requested_site_id
    sites = AutopublishAi.Themes.list_sites_for_workspace(socket.assigns.workspace_id)
    current_site = Enum.find(sites, &(&1.slug == site_id))

    cond do
      site_scoped_redirect_required?(socket.assigns.live_action, requested_site_id) and
          not is_nil(current_site) ->
        {:noreply,
         socket
         |> assign(:current_url, current_uri)
         |> assign(:site_id, current_site.slug)
         |> assign(:sites, sites)
         |> push_navigate(to: dashboard_path(current_site, socket.assigns.live_action))}

      invalid_site_slug_selected?(requested_site_id, current_site) ->
        {:noreply,
         socket
         |> assign(:current_url, current_uri)
         |> assign(:site_id, site_id)
         |> assign(:sites, sites)
         |> put_flash(:error, "Site not found.")
         |> push_navigate(to: dashboard_path(nil, :sites))}

      site_scoped_redirect_required?(socket.assigns.live_action, requested_site_id) ->
        {:noreply,
         socket
         |> assign(:current_url, current_uri)
         |> assign(:site_id, site_id)
         |> assign(:sites, sites)
         |> put_flash(:info, "Select a site to continue.")
         |> push_navigate(to: dashboard_path(nil, :sites))}

      no_site_redirect_required?(socket.assigns.live_action, sites) ->
        {:noreply,
         socket
         |> assign(:current_url, current_uri)
         |> assign(:site_id, site_id)
         |> assign(:sites, sites)
         |> put_flash(:info, "Select a site to continue.")
         |> push_navigate(to: dashboard_path(nil, :sites))}

      true ->
        socket =
          socket
          |> assign(:current_url, current_uri)
          |> assign(:site_id, site_id)
          |> assign(:sites, sites)
          |> assign_page(socket.assigns.live_action, params)
          |> assign(:route_params, params)
          |> maybe_start_keyword_research()
          |> maybe_start_article_auto_generate(current_uri)

        {:noreply, socket}
    end
  end

  @spec site_scoped_redirect_required?(atom(), String.t() | nil) :: boolean()
  defp site_scoped_redirect_required?(action, requested_site_id) do
    is_nil(requested_site_id) and action in site_required_actions()
  end

  @spec invalid_site_slug_selected?(String.t() | nil, map() | nil) :: boolean()
  defp invalid_site_slug_selected?(requested_site_id, current_site) do
    not is_nil(requested_site_id) and is_nil(current_site)
  end

  @spec no_site_redirect_required?(atom(), [map()]) :: boolean()
  defp no_site_redirect_required?(action, sites) do
    Enum.empty?(sites) and action in no_site_redirect_actions()
  end

  @spec site_required_actions() :: [atom()]
  defp site_required_actions do
    [
      :new_article,
      :keyword_research,
      :youtube_to_blog,
      :analytics,
      :site_inspector
    ]
  end

  @spec no_site_redirect_actions() :: [atom()]
  defp no_site_redirect_actions do
    site_required_actions() ++
      [
        :articles,
        :new_article,
        :article_detail,
        :auto_blogging,
        :bulk_generate,
        :brand_analysis,
        :ai_visibility,
        :micro_tools,
        :micro_tool_detail,
        :integrations,
        :integration_detail,
        :billing,
        :team,
        :settings
      ]
  end

  @spec resolve_live_locale(map(), map()) :: String.t()
  defp resolve_live_locale(params, session) do
    Locale.resolve(
      Map.get(params, "locale"),
      Map.get(session, "locale") || Map.get(session, :locale),
      []
    )
    |> Locale.put_locale()
  end

  @spec apply_live_locale(Phoenix.LiveView.Socket.t(), map()) :: Phoenix.LiveView.Socket.t()
  defp apply_live_locale(socket, params) do
    locale =
      Locale.resolve(Map.get(params, "locale"), Map.get(socket.assigns, :locale), [])
      |> Locale.put_locale()

    assign(socket, :locale, locale)
  end

  @impl true
  @spec handle_event(String.t(), map(), Phoenix.LiveView.Socket.t()) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  def handle_event("set_billing_period", %{"period" => period}, socket)
      when period in ["monthly", "annual"] do
    {:noreply, assign(socket, :billing_period, period)}
  end

  def handle_event("set_settings_tab", %{"tab" => tab}, socket) do
    {:noreply, assign_workspace_settings_tab(socket, tab)}
  end

  def handle_event("set_site_settings_tab", %{"tab" => tab}, socket) do
    {:noreply, assign(socket, :site_settings_tab, tab)}
  end

  def handle_event("set_keyword_tab", %{"tab" => tab}, socket)
      when tab in ["related", "my_research", "whos_blog", "auto_blogging"] do
    {:noreply, assign(socket, :keyword_tab, tab)}
  end

  def handle_event("set_keyword_country", %{"country" => country}, socket) do
    {:noreply, assign(socket, :keyword_country, country)}
  end

  def handle_event("set_tool_filter", %{"filter" => filter}, socket) do
    {:noreply, assign(socket, :tool_filter, normalize_tool_filter(filter))}
  end

  defp normalize_tool_filter("SEO Magic"), do: "SEO"
  defp normalize_tool_filter(filter), do: filter

  def handle_event("save_workspace_settings", %{"settings" => params}, socket) do
    workspace = socket.assigns.workspace
    settings = Map.merge(Map.get(workspace, :settings) || %{}, params)
    settings = Map.put(settings, "ai_model", workspace_generation_model(workspace, settings))

    changeset =
      WorkspaceSettingsForm.changeset(
        %WorkspaceSettingsForm{},
        settings,
        workspace.plan_key,
        socket.assigns.settings_tab
      )

    if changeset.valid? do
      case Repo.update(Workspace.update_changeset(workspace, %{settings: settings})) do
        {:ok, updated_workspace} ->
          {:noreply,
           socket
           |> assign(:workspace, updated_workspace)
           |> assign(:workspace_settings, settings)
           |> assign(
             :workspace_settings_form,
             workspace_settings_form(updated_workspace, socket.assigns.settings_tab)
           )
           |> put_flash(:info, "Workspace settings saved.")}

        {:error, reason} ->
          raise "failed to save workspace settings: #{inspect(reason)}"
      end
    else
      {:noreply,
       socket
       |> assign(
         :workspace_settings_form,
         workspace_settings_form(
           %{workspace | settings: settings},
           socket.assigns.settings_tab,
           :validate
         )
       )}
    end
  end

  def handle_event("refresh_brand_analysis", _params, socket) do
    site = current_site!(socket)
    BrandAnalysis.refresh_site!(socket.assigns.workspace_id, site.id)

    {:noreply,
     socket
     |> assign(
       :brand_analysis_result,
       load_brand_analysis_result(socket.assigns.workspace_id, site.id)
     )
     |> assign(
       :brand_analysis_runs,
       load_brand_analysis_runs(socket.assigns.workspace_id, site.id)
     )
     |> put_flash(:info, "Brand analysis saved.")}
  end

  def handle_event("open_billing_portal", _params, socket) do
    workspace_id = socket.assigns.workspace_id

    {:noreply,
     socket
     |> start_async(:billing_portal, fn ->
       Service.create_portal(%{workspace_id: workspace_id})
     end)}
  end

  def handle_event("start_checkout", %{"plan" => plan} = params, socket) do
    interval = Map.get(params, "interval") || socket.assigns.billing_period
    workspace_id = socket.assigns.workspace_id
    user_id = socket.assigns.user_id || raise("dashboard session is missing user_id")

    success_url =
      AutopublishAiWeb.Endpoint.url() <> dashboard_path(socket.assigns.site_id, :billing)

    {:noreply,
     socket
     |> start_async(:billing_checkout, fn ->
       Service.create_checkout(
         %{
           workspace_id: workspace_id,
           user_id: user_id
         },
         %{"plan" => plan, "interval" => interval, "success_url" => success_url}
       )
     end)}
  end

  def handle_event("change_create_site", %{"create_site" => params}, socket) do
    {:noreply, assign(socket, :create_site_form, create_site_form(params, :validate))}
  end

  def handle_event("create_site", %{"create_site" => params}, socket) do
    changeset = CreateSiteForm.changeset(%CreateSiteForm{}, params)

    if changeset.valid? do
      case Service.create_site(%{workspace_id: socket.assigns.workspace_id}, params) do
        {:ok, site} ->
          {:noreply,
           socket
           |> assign(:create_site_form, create_site_form())
           |> assign(
             :sites,
             AutopublishAi.Themes.list_sites_for_workspace(socket.assigns.workspace_id)
           )
           |> put_flash(:info, "Site created.")
           |> push_navigate(to: dashboard_path(site, :site_detail))}

        {:error, :site_slug_taken} ->
          {:noreply,
           assign(
             socket,
             :create_site_form,
             create_site_form_with_error(params, :slug, "is already taken")
           )}

        {:error, :invalid_site_slug} ->
          {:noreply,
           assign(
             socket,
             :create_site_form,
             create_site_form_with_error(
               params,
               :slug,
               "must use lowercase letters, numbers, and single hyphens only"
             )
           )}

        {:error, reason} ->
          raise "failed to create site: #{inspect(reason)}"
      end
    else
      {:noreply, assign(socket, :create_site_form, create_site_form(params, :validate))}
    end
  end

  def handle_event("change_site_settings", %{"site_settings" => params}, socket) do
    {:noreply,
     assign(
       socket,
       :site_settings_form,
       site_settings_form_change(socket.assigns.site, params, :validate)
     )}
  end

  def handle_event("change_theme_config", %{"theme_config" => params}, socket) do
    {:noreply,
     socket
     |> assign(:theme_slug, Map.get(params, "theme_slug", socket.assigns.theme_slug))
     |> assign(
       :theme_config_form,
       theme_config_form(
         params,
         Map.get(params, "theme_slug", socket.assigns.theme_slug),
         :validate
       )
     )}
  end

  def handle_event("change_keyword_research", %{"keyword_research" => params}, socket) do
    {:noreply,
     socket
     |> assign(:keyword_research_form, keyword_research_form(params, :validate))
     |> assign(:keyword_research_params, normalize_keyword_research_params(params))}
  end

  def handle_event("change_site_onboarding", %{"site_onboarding" => params}, socket) do
    {:noreply,
     socket
     |> assign(:site_onboarding_form, site_onboarding_form(params, :validate))
     |> assign(:site_onboarding_error, nil)}
  end

  def handle_event("change_article", %{"article" => params}, socket) do
    {:noreply,
     assign(
       socket,
       :article_form,
       article_form(
         socket.assigns.workspace,
         socket.assigns.article_selected_keywords,
         params,
         :validate
       )
     )}
  end

  def handle_event("toggle_article_keyword", %{"keyword" => keyword}, socket) do
    selected_keywords = toggle_article_keyword(socket.assigns.article_selected_keywords, keyword)
    form_params = article_form_params(socket.assigns.article_form)
    normalized_keyword = normalize_article_form_text(keyword)
    current_title = normalize_article_form_text(Map.get(form_params, "title"))

    form_params =
      cond do
        current_title == "" and selected_keywords != [] ->
          Map.put(form_params, "title", List.first(selected_keywords))

        current_title == normalized_keyword and normalized_keyword not in selected_keywords ->
          case selected_keywords do
            [next_keyword | _rest] -> Map.put(form_params, "title", next_keyword)
            [] -> Map.put(form_params, "title", "")
          end

        true ->
          form_params
      end

    {:noreply,
     socket
     |> assign(:article_selected_keywords, selected_keywords)
     |> assign(
       :article_form,
       article_form(socket.assigns.workspace, selected_keywords, form_params, :validate)
     )}
  end

  def handle_event("set_article_primary_keyword", %{"keyword" => keyword}, socket) do
    selected_keywords =
      ensure_article_keyword_selected(socket.assigns.article_selected_keywords, keyword)

    form_params =
      socket.assigns.article_form
      |> article_form_params()
      |> Map.put("title", keyword)

    {:noreply,
     socket
     |> assign(:article_selected_keywords, selected_keywords)
     |> assign(
       :article_form,
       article_form(socket.assigns.workspace, selected_keywords, form_params, :validate)
     )}
  end

  def handle_event("load_article_keyword_page", %{"page" => page}, socket) do
    page_number = parse_positive_integer(page, 1)
    locale = Map.get(socket.assigns.keyword_research_params || %{}, "locale", "en-US")
    site_id = current_site_id!(socket)

    {:noreply,
     socket
     |> assign(:article_keyword_page_number, page_number)
     |> assign(
       :article_keyword_results,
       load_keyword_results_page(site_id, page_number, locale)
     )}
  end

  def handle_event("change_youtube_import", %{"youtube_import" => params}, socket) do
    {:noreply, assign(socket, :youtube_form, youtube_form(params, :validate))}
  end

  def handle_event("change_integration", %{"integration" => params}, socket) do
    provider =
      Map.get(socket.assigns.route_params, "provider") ||
        raise("integration change requires provider")

    {:noreply, assign(socket, :integration_form, integration_form(params, :validate, provider))}
  end

  def handle_event("open_team_invite_form", _params, socket) do
    {:noreply, assign(socket, :team_invite_open, true)}
  end

  def handle_event("close_team_invite_form", _params, socket) do
    {:noreply,
     socket
     |> assign(:team_invite_open, false)
     |> assign(:team_invite_form, team_invite_form())}
  end

  def handle_event("change_team_invite", %{"team_invite" => params}, socket) do
    {:noreply, assign(socket, :team_invite_form, team_invite_form(params, :validate))}
  end

  def handle_event("invite_teammate", %{"team_invite" => params}, socket) do
    workspace_id = socket.assigns.workspace_id
    invited_by_user_id = socket.assigns.user_id || raise("dashboard session is missing user_id")
    changeset = TeamInviteForm.changeset(%TeamInviteForm{}, params)

    if changeset.valid? do
      email =
        Map.get(params, "email", "")
        |> to_string()
        |> String.trim()

      role = Map.get(params, "role", "member")

      case Repo.get_by(User, email: String.downcase(email)) do
        nil ->
          case Service.create_team_invite(%{
                 "workspace_id" => workspace_id,
                 "invited_by_user_id" => invited_by_user_id,
                 "email" => email,
                 "role" => role
               }) do
            {:ok, _invite} ->
              {:noreply,
               socket
               |> assign(:team_invite_open, false)
               |> assign(:team_invite_form, team_invite_form())
               |> refresh_team_surface_state()
               |> put_flash(:info, "Invitation sent to #{email}.")}

            {:error, reason} ->
              raise "failed to create team invite: #{inspect(reason)}"
          end

        user ->
          case Service.add_workspace_member(%{
                 "workspace_id" => workspace_id,
                 "invited_by_user_id" => invited_by_user_id,
                 "user_id" => user.id,
                 "role" => role
               }) do
            {:ok, _result} ->
              {:noreply,
               socket
               |> assign(:team_invite_open, false)
               |> assign(:team_invite_form, team_invite_form())
               |> refresh_team_surface_state()
               |> put_flash(:info, "Added #{email} to the workspace.")}

            {:error, reason} ->
              raise "failed to add teammate: #{inspect(reason)}"
          end
      end
    else
      {:noreply, assign(socket, :team_invite_form, team_invite_form(params, :validate))}
    end
  end

  def handle_event("open_domain_wizard", _params, socket) do
    {:noreply,
     socket
     |> assign(:domain_wizard_step, "domain")
     |> assign(:domain_wizard_form, domain_wizard_form())
     |> assign(:domain_wizard_result, nil)}
  end

  def handle_event("close_domain_wizard", _params, socket) do
    {:noreply,
     socket
     |> assign(:domain_wizard_step, nil)
     |> assign(:domain_wizard_form, domain_wizard_form())
     |> assign(:domain_wizard_result, nil)}
  end

  def handle_event("change_domain_wizard", %{"domain_wizard" => params}, socket) do
    {:noreply, assign(socket, :domain_wizard_form, domain_wizard_form(params, :validate))}
  end

  def handle_event("next_domain_wizard_step", %{"domain_wizard" => params}, socket) do
    domain = normalize_domain(Map.get(params, "domain", ""))

    changeset = DomainWizardForm.changeset(%DomainWizardForm{}, Map.put(params, "domain", domain))

    if changeset.valid? do
      {:noreply,
       socket
       |> assign(:domain_wizard_step, "provider")
       |> assign(:domain_wizard_form, domain_wizard_form(Map.put(params, "domain", domain)))}
    else
      {:noreply,
       assign(
         socket,
         :domain_wizard_form,
         domain_wizard_form(Map.put(params, "domain", domain), :validate)
       )}
    end
  end

  def handle_event("create_domain", %{"domain_wizard" => params}, socket) do
    workspace_id = socket.assigns.workspace_id
    site = current_site!(socket)
    domain = normalize_domain(Map.get(params, "domain", ""))
    dns_provider = Map.get(params, "dns_provider", "manual")

    cloudflare_zone_id =
      case Map.get(params, "cloudflare_zone_id") do
        value when is_binary(value) ->
          value = String.trim(value)
          if value == "", do: nil, else: value

        _ ->
          nil
      end

    changeset = DomainWizardForm.changeset(%DomainWizardForm{}, Map.put(params, "domain", domain))

    cond do
      not changeset.valid? ->
        {:noreply,
         assign(
           socket,
           :domain_wizard_form,
           domain_wizard_form(Map.put(params, "domain", domain), :validate)
         )}

      dns_provider != "manual" ->
        {:noreply,
         socket
         |> assign(:domain_wizard_step, "provider")
         |> assign(
           :domain_wizard_form,
           domain_wizard_form(Map.put(params, "domain", domain), :validate)
         )
         |> put_flash(:error, "Could not add custom domain")}

      true ->
        with {:ok, created_domain} <-
               Ash.create(
                 AutopublishAi.Content.Resources.CustomDomain,
                 domain_create_attrs(
                   site.id,
                   workspace_id,
                   domain,
                   dns_provider,
                   cloudflare_zone_id
                 ),
                 action: :add_domain,
                 domain: AutopublishAi.Content,
                 tenant: workspace_id
               ) do
          case start_domain_verification(created_domain, workspace_id) do
            {:ok, _updated_domain} ->
              {:noreply,
               socket
               |> refresh_domain_surface_state()
               |> assign(:domain_wizard_step, "success")
               |> assign(:domain_wizard_result, %{
                 "domain" => domain,
                 "dns_provider" => dns_provider,
                 "ssl_status" => "pending"
               })
               |> assign(:domain_wizard_form, domain_wizard_form())
               |> put_flash(:info, "Domain added and verification started.")}

            {:error, reason} ->
              Logger.warning("[create_domain] failed for domain=#{domain}: #{inspect(reason)}")

              {:noreply,
               socket
               |> refresh_domain_surface_state()
               |> put_flash(:error, "Could not start domain verification. Please try again.")}
          end
        else
          {:error, reason} ->
            Logger.warning("[create_domain] failed for domain=#{domain}: #{inspect(reason)}")

            {:noreply,
             socket
             |> assign(:domain_wizard_step, "provider")
             |> assign(
               :domain_wizard_form,
               domain_wizard_form(Map.put(params, "domain", domain), :validate)
             )
             |> put_flash(:error, "Could not add custom domain")}
        end
    end
  end

  def handle_event("run_site_onboarding_scrape", %{"site_onboarding" => params}, socket) do
    site = current_site!(socket)
    workspace_id = socket.assigns.workspace_id
    changeset = SiteOnboardingForm.changeset(%SiteOnboardingForm{}, params)

    if changeset.valid? do
      {:noreply,
       socket
       |> assign(:site_onboarding_form, site_onboarding_form(params))
       |> assign(:site_onboarding_status, "scraping")
       |> assign(:site_onboarding_error, nil)
       |> assign(:site_onboarding_preview, nil)
       |> start_async(:site_onboarding_scrape, fn ->
         Service.onboard_site(%{workspace_id: workspace_id}, site.id, params)
       end)}
    else
      {:noreply, assign(socket, :site_onboarding_form, site_onboarding_form(params, :validate))}
    end
  end

  def handle_event("regenerate_site_brand", %{"website_url" => website_url}, socket) do
    site = current_site!(socket)
    workspace_id = socket.assigns.workspace_id

    {:noreply,
     socket
     |> assign(:site_onboarding_error, nil)
     |> start_async(:site_brand_regen, fn ->
       Service.onboard_site(%{workspace_id: workspace_id}, site.id, %{
         "landing_page_url" => website_url
       })
     end)}
  end

  def handle_event("save_site_settings", %{"site_settings" => params}, socket) do
    site = current_site!(socket)
    attrs = site_settings_form_data(site) |> Map.merge(params)
    changeset = SiteSettingsForm.changeset(%SiteSettingsForm{}, attrs)

    if changeset.valid? do
      case Service.update_site(%{workspace_id: socket.assigns.workspace_id}, site.id, params) do
        {:ok, updated_site} ->
          next_socket =
            socket
            |> assign(:site, updated_site)
            |> assign(
              :sites,
              AutopublishAi.Themes.list_sites_for_workspace(socket.assigns.workspace_id)
            )
            |> assign(:site_settings_form, site_settings_form_for_site(updated_site))
            |> put_flash(:info, "Site settings saved.")

          if updated_site.slug != socket.assigns.site_id do
            {:noreply, push_navigate(next_socket, to: dashboard_path(updated_site, :site_detail))}
          else
            {:noreply, next_socket}
          end

        {:error, :site_slug_taken} ->
          {:noreply,
           assign(
             socket,
             :site_settings_form,
             site_settings_form_with_error(attrs, :slug, "is already taken")
           )}

        {:error, :invalid_site_slug} ->
          {:noreply,
           assign(
             socket,
             :site_settings_form,
             site_settings_form_with_error(
               attrs,
               :slug,
               "must use lowercase letters, numbers, and single hyphens only"
             )
           )}

        {:error, %Ecto.Changeset{} = changeset} ->
          {:noreply, assign(socket, :site_settings_form, to_form(changeset, as: :site_settings))}

        {:error, reason} ->
          raise "failed to save site settings: #{inspect(reason)}"
      end
    else
      {:noreply,
       assign(
         socket,
         :site_settings_form,
         site_settings_form_change(socket.assigns.site, params, :validate)
       )}
    end
  end

  def handle_event("run_keyword_research", %{"keyword_research" => params}, socket) do
    changeset = KeywordResearchForm.changeset(%KeywordResearchForm{}, params)

    if changeset.valid? do
      begin_keyword_research(socket, params, 1)
    else
      {:noreply, assign(socket, :keyword_research_form, keyword_research_form(params, :validate))}
    end
  end

  def handle_event("load_keyword_research_page", %{"page" => page}, socket) do
    params = socket.assigns.keyword_research_params || %{}
    begin_keyword_research(socket, params, parse_positive_integer(page, 1))
  end

  def handle_event("create_article", %{"article" => params}, socket) do
    selected_keywords = normalize_article_keywords(socket.assigns.article_selected_keywords)

    params =
      params
      |> Map.put("keywords_csv", Enum.join(selected_keywords, ", "))
      |> maybe_default_primary_keyword(selected_keywords)

    article_keywords =
      ensure_article_keyword_selected(selected_keywords, Map.get(params, "title"))

    changeset = ArticleForm.changeset(%ArticleForm{}, params)
    generation_model = Map.get(params, "generation_model")

    if changeset.valid? and
         generation_model in ArticleGeneration.available_models_for_plan(
           socket.assigns.workspace.plan_key
         ) do
      site = current_site!(socket)

      params =
        Map.put(
          params,
          "site_id",
          site.id
        )
        |> Map.put("keywords", article_keywords)

      case Service.create_article(
             %{
               workspace_id: socket.assigns.workspace_id,
               user_id: socket.assigns.user_id || raise("dashboard session is missing user_id")
             },
             params
           ) do
        {:ok, %{article: article}} ->
          {:noreply,
           socket
           |> assign(:article_selected_keywords, [])
           |> assign(:article_form, article_form(socket.assigns.workspace, []))
           |> put_flash(:info, "Draft article created.")
           |> push_navigate(
             to:
               dashboard_path(socket.assigns.site_id, {:article, article.id}) <>
                 "?auto_generate=true"
           )}

        {:error, reason} ->
          raise "failed to create article: #{inspect(reason)}"
      end
    else
      {:noreply,
       assign(
         socket,
         :article_form,
         article_form(socket.assigns.workspace, selected_keywords, params, :validate)
       )}
    end
  end

  def handle_event("article_editor_saved", %{"article_id" => article_id} = params, socket) do
    case Service.update_article(
           %{
             workspace_id: socket.assigns.workspace_id,
             user_id: socket.assigns.user_id || raise("article editor requires user_id")
           },
           article_id,
           params
         ) do
      {:ok, %{article: article}} ->
        {:reply,
         %{
           content_html: article.content_html,
           content_markdown: article.content_markdown,
           title: article.title,
           slug: article.slug,
           keywords: article.keywords || [],
           target_word_count: article.target_word_count || 2000,
           generation_model: article.generation_model,
           images_per_article:
             Map.get(article, :images_per_article) || Map.get(article, "images_per_article"),
           visual_source: Map.get(article, :visual_source) || Map.get(article, "visual_source"),
           country: article.country,
           locale: article.locale
         },
         socket
         |> assign(:article, article)
         |> assign(:article_editor_sync_status, "synced")}

      {:error, reason} ->
        raise "failed to save article editor content: #{inspect(reason)}"
    end
  end

  def handle_event("article_editor_sync_state", %{"status" => status}, socket)
      when status in ["dirty", "syncing", "synced", "error"] do
    {:noreply, assign(socket, :article_editor_sync_status, status)}
  end

  def handle_event("article_editor_sync_state", %{"status" => status}, _socket) do
    raise "unexpected article editor sync status: #{inspect(status)}"
  end

  def handle_event("change_generation_model", %{"ai_model" => ai_model}, socket) do
    workspace = socket.assigns.workspace

    if length(ArticleGeneration.available_models_for_plan(workspace.plan_key)) <= 1 do
      raise "generation model selection is only available on plans with frontier model access"
    end

    if ai_model not in ArticleGeneration.available_models_for_plan(workspace.plan_key) do
      raise "unsupported generation model: #{inspect(ai_model)}"
    end

    settings = Map.put(Map.get(workspace, :settings) || %{}, "ai_model", ai_model)

    case Repo.update(Workspace.update_changeset(workspace, %{settings: settings})) do
      {:ok, updated_workspace} ->
        {:reply, %{ai_model: ai_model},
         socket
         |> assign(:workspace, updated_workspace)
         |> assign(:workspace_settings, settings)}

      {:error, reason} ->
        raise "failed to update generation model: #{inspect(reason)}"
    end
  end

  def handle_event(
        "article_search_free_images",
        %{"provider" => provider, "query" => query} = params,
        socket
      ) do
    limit = parse_positive_integer(Map.get(params, "limit", 6), 6)

    case search_free_images(provider, query, limit) do
      {:ok, results} ->
        {:reply, %{results: results},
         push_article_image_results(socket, "article_search_free_images", results)}

      {:error, reason} ->
        raise "failed to search free images: #{inspect(reason)}"
    end
  end

  def handle_event("article_generate_ai_images", %{"count" => count, "prompt" => prompt}, socket) do
    image_count = parse_positive_integer(count, 1)
    context = %{workspace_id: socket.assigns.workspace_id}

    results =
      1..image_count
      |> Enum.map(fn _ ->
        case Service.generate_image(context, %{"prompt" => prompt}) do
          {:ok, %{image_asset: image_asset}} ->
            %{image_url: image_asset.url, title: prompt, provider: "ai"}

          {:error, reason} ->
            raise "failed to generate ai image: #{inspect(reason)}"
        end
      end)

    {:reply, %{results: results},
     push_article_image_results(socket, "article_generate_ai_images", results)}
  end

  def handle_event("article_generate_ai_images", %{"prompts" => prompts}, socket)
      when is_list(prompts) and prompts != [] do
    context = %{workspace_id: socket.assigns.workspace_id}

    results =
      Enum.map(prompts, fn prompt ->
        title = prompt["title"] || prompt[:title] || prompt["prompt"] || prompt[:prompt]
        prompt_text = prompt["prompt"] || prompt[:prompt] || raise("ai image prompt is required")

        case Service.generate_image(context, %{"prompt" => prompt_text}) do
          {:ok, %{image_asset: image_asset}} ->
            %{image_url: image_asset.url, title: title, provider: "ai", prompt: prompt_text}

          {:error, reason} ->
            raise "failed to generate ai image: #{inspect(reason)}"
        end
      end)

    {:reply, %{results: results},
     push_article_image_results(socket, "article_generate_ai_images", results)}
  end

  @spec push_article_image_results(Phoenix.LiveView.Socket.t(), String.t(), [map()]) ::
          Phoenix.LiveView.Socket.t()
  defp push_article_image_results(socket, event, results) do
    push_event(socket, "dashboard:article-image-results", %{
      event: event,
      request_id: Ecto.UUID.generate(),
      results: results
    })
  end

  def handle_event("article_action", %{"action" => action} = params, socket)
      when action in ["draft", "generate_draft", "rewrite_article", "seo_pass", "publish"] do
    article_id =
      Map.get(socket.assigns.route_params, "article_id") ||
        raise("article action requires article_id")

    case action do
      "generate_draft" ->
        {:reply, %{started: true}, start_article_generation(socket, article_id, params)}

      "rewrite_article" ->
        generation_params =
          Map.put(
            params,
            "provider_model",
            article_generation_model(socket.assigns.article, socket.assigns.workspace, params)
          )

        workspace_id = socket.assigns.workspace_id

        {:reply, %{started: true},
         socket
         |> assign(:generation_status, "rewriting")
         |> start_async(:rewrite_article, fn ->
           case Service.run_article_generation(
                  %{workspace_id: workspace_id},
                  article_id,
                  "rewrite_article",
                  generation_params
                ) do
             {:ok, %{article: updated_article}} ->
               {:ok, updated_article}

             {:error, reason} ->
               {:error, reason}
           end
         end)}

      "seo_pass" ->
        generation_params =
          Map.put(
            params,
            "provider_model",
            article_generation_model(socket.assigns.article, socket.assigns.workspace, params)
          )

        workspace_id = socket.assigns.workspace_id

        {:reply, %{started: true},
         socket
         |> assign(:generation_status, "optimizing")
         |> start_async(:seo_pass, fn ->
           case Service.run_article_generation(
                  %{workspace_id: workspace_id},
                  article_id,
                  "seo_pass",
                  generation_params
                ) do
             {:ok, %{article: updated_article}} ->
               {:ok, updated_article}

             {:error, reason} ->
               {:error, reason}
           end
         end)}

      "draft" ->
        case Service.update_article(
               %{
                 workspace_id: socket.assigns.workspace_id,
                 user_id: socket.assigns.user_id || raise("dashboard session is missing user_id")
               },
               article_id,
               params
             ) do
          {:ok, _result} -> {:noreply, put_flash(socket, :info, "Draft saved.")}
          {:error, reason} -> raise "failed to save draft: #{inspect(reason)}"
        end

      "publish" ->
        provider =
          Map.get(params, "provider") || Map.get(socket.assigns.site, :cms_type) || "wordpress"

        case Service.publish_article(%{workspace_id: socket.assigns.workspace_id}, article_id, %{
               "provider" => provider
             }) do
          {:ok, _result} -> {:noreply, put_flash(socket, :info, "Article published.")}
          {:error, reason} -> raise "failed to publish article: #{inspect(reason)}"
        end
    end
  end

  def handle_event("import_youtube", %{"youtube_import" => params}, socket) do
    site = current_site!(socket)
    changeset = YouTubeImportForm.changeset(%YouTubeImportForm{}, params)

    if changeset.valid? do
      params = Map.put(params, "site_id", site.id)

      case Service.import_youtube(
             %{
               workspace_id: socket.assigns.workspace_id,
               user_id: socket.assigns.user_id || raise("youtube import requires user_id")
             },
             params
           ) do
        {:ok, %{article_ids: article_ids}} ->
          {:noreply,
           socket
           |> assign(:youtube_form, youtube_form())
           |> assign(:youtube_article_page_number, 1)
           |> assign(:youtube_articles, load_youtube_articles(site.id, 1))
           |> assign(:youtube_article_next_page, youtube_articles_next_page(site.id, 1))
           |> assign(:articles, load_dashboard_articles(socket.assigns.workspace_id, site.id))
           |> put_flash(:info, "Created #{length(article_ids)} article draft(s) from YouTube.")}

        {:error, reason} ->
          raise "failed to import youtube urls: #{inspect(reason)}"
      end
    else
      {:noreply, assign(socket, :youtube_form, youtube_form(params, :validate))}
    end
  end

  def handle_event("run_site_inspector", params, socket) do
    site = current_site!(socket)
    url = Map.get(params, "url") || "https://#{site.primary_domain}"

    case Service.run_site_inspector(%{workspace_id: socket.assigns.workspace_id}, %{
           "site_id" => site.id,
           "url" => url
         }) do
      {:ok, %{cached_summary: summary}} ->
        {:noreply,
         socket
         |> assign(:site_inspector_result, summary)
         |> put_flash(:info, "Site inspection completed.")}

      {:error, reason} ->
        raise "failed to run site inspector: #{inspect(reason)}"
    end
  end

  def handle_event("load_youtube_article_page", %{"page" => page}, socket) do
    site = current_site!(socket)
    page_number = parse_positive_integer(page, 1)

    {:noreply,
     socket
     |> assign(:youtube_article_page_number, page_number)
     |> assign(:youtube_articles, load_youtube_articles(site.id, page_number))
     |> assign(:youtube_article_next_page, youtube_articles_next_page(site.id, page_number))}
  end

  def handle_event("open_bulk_keywords_modal", _params, socket) do
    case site_record_id(socket.assigns.site) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:info, "Select a site to continue.")
         |> push_navigate(to: ~p"/dashboard/sites")}

      site_id ->
        {:noreply,
         socket
         |> assign(:bulk_generate_modal, "keywords")
         |> assign(
           :bulk_keywords_form,
           if(bulk_generate_surface?(socket),
             do: bulk_batch_keywords_form(),
             else: bulk_keywords_form()
           )
         )
         |> assign(:bulk_keywords_selected, [])
         |> assign(:bulk_keyword_pool, load_bulk_keyword_pool(site_id))
         |> assign(
           :bulk_youtube_form,
           if(bulk_generate_surface?(socket),
             do: bulk_batch_youtube_form(),
             else: bulk_youtube_form()
           )
         )}
    end
  end

  def handle_event("open_bulk_youtube_modal", _params, socket) do
    case site_record_id(socket.assigns.site) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:info, "Select a site to continue.")
         |> push_navigate(to: ~p"/dashboard/sites")}

      _site_id ->
        {:noreply,
         socket
         |> assign(:bulk_generate_modal, "youtube")
         |> assign(
           :bulk_youtube_form,
           if(bulk_generate_surface?(socket),
             do: bulk_batch_youtube_form(),
             else: bulk_youtube_form()
           )
         )}
    end
  end

  def handle_event("close_bulk_generate_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:bulk_generate_modal, nil)
     |> assign(
       :bulk_keywords_form,
       if(bulk_generate_surface?(socket),
         do: bulk_batch_keywords_form(),
         else: bulk_keywords_form()
       )
     )
     |> assign(:bulk_keywords_selected, [])
     |> assign(
       :bulk_youtube_form,
       if(bulk_generate_surface?(socket),
         do: bulk_batch_youtube_form(),
         else: bulk_youtube_form()
       )
     )}
  end

  def handle_event("change_bulk_keywords", %{"bulk_keywords" => params}, socket) do
    selected_keywords = parse_bulk_keywords(Map.get(params, "keywords_csv"))

    if bulk_generate_surface?(socket) do
      {:noreply,
       socket
       |> assign(:bulk_keywords_selected, selected_keywords)
       |> assign(:bulk_keywords_form, bulk_batch_keywords_form(params, :validate))}
    else
      {:noreply,
       socket
       |> assign(:bulk_keywords_selected, selected_keywords)
       |> assign(:bulk_keywords_form, bulk_keywords_form(params, :validate))}
    end
  end

  def handle_event("set_bulk_keywords_mode", %{"mode" => mode}, socket) do
    if bulk_generate_surface?(socket) do
      params =
        bulk_batch_keywords_params(
          socket.assigns.bulk_keywords_form,
          socket.assigns.bulk_keywords_selected,
          mode
        )

      {:noreply, assign(socket, :bulk_keywords_form, bulk_batch_keywords_form(params, :validate))}
    else
      params =
        %{
          "selection_mode" => mode,
          "keywords_csv" => Enum.join(socket.assigns.bulk_keywords_selected, ", "),
          "cadence" => "now"
        }

      {:noreply, assign(socket, :bulk_keywords_form, bulk_keywords_form(params, :validate))}
    end
  end

  def handle_event("toggle_bulk_keyword", %{"keyword" => keyword}, socket) do
    selected_keywords =
      toggle_bulk_keyword_selection(socket.assigns.bulk_keywords_selected, keyword)

    if bulk_generate_surface?(socket) do
      params =
        bulk_batch_keywords_params(socket.assigns.bulk_keywords_form, selected_keywords)

      {:noreply,
       socket
       |> assign(:bulk_keywords_selected, selected_keywords)
       |> assign(:bulk_keywords_form, bulk_batch_keywords_form(params, :validate))}
    else
      params = %{
        "selection_mode" => bulk_keywords_mode(socket.assigns.bulk_keywords_form),
        "keywords_csv" => Enum.join(selected_keywords, ", "),
        "cadence" => "now"
      }

      {:noreply,
       socket
       |> assign(:bulk_keywords_selected, selected_keywords)
       |> assign(:bulk_keywords_form, bulk_keywords_form(params, :validate))}
    end
  end

  def handle_event("queue_bulk_keywords", %{"bulk_keywords" => params}, socket) do
    if bulk_generate_surface?(socket) do
      changeset =
        BulkGenerateBatchKeywordsForm.changeset(%BulkGenerateBatchKeywordsForm{}, params)

      if changeset.valid? do
        site = current_site!(socket)

        case Service.generate_bulk_keyword_drafts(
               %{workspace_id: socket.assigns.workspace_id, user_id: socket.assigns.user_id},
               Map.put(params, "site_id", site.id)
             ) do
          {:ok, result} ->
            {:noreply,
             socket
             |> assign(:bulk_generate_modal, nil)
             |> assign(:bulk_keywords_form, bulk_batch_keywords_form())
             |> assign(:bulk_keywords_selected, [])
             |> assign(:bulk_generation_result, result)
             |> put_flash(:info, "Generated #{result.article_count} drafts.")}

          {:error, reason} ->
            raise "failed to generate bulk keyword drafts: #{inspect(reason)}"
        end
      else
        {:noreply,
         assign(socket, :bulk_keywords_form, bulk_batch_keywords_form(params, :validate))}
      end
    else
      changeset = BulkGenerateKeywordsForm.changeset(%BulkGenerateKeywordsForm{}, params)

      if changeset.valid? do
        site = current_site!(socket)
        selection_mode = Map.get(params, "selection_mode") || "chips"
        selected_keywords = bulk_keywords_from_params(params)
        cadence = bulk_schedule_cadence(params)

        source_config_json =
          case selection_mode do
            "ai" ->
              %{"selection_mode" => "ai"}

            "chips" ->
              %{"selection_mode" => "chips", "keywords" => selected_keywords}
          end

        case Service.create_schedule(%{workspace_id: socket.assigns.workspace_id}, %{
               "site_id" => site.id,
               "source_type" => "keyword",
               "source_config_json" => source_config_json,
               "cadence" => cadence,
               "max_per_run" => 1,
               "target_status" => "draft",
               "enabled" => true
             }) do
          {:ok, _schedule} ->
            flash_message =
              case selection_mode do
                "ai" ->
                  "AI-picked keyword batch queued."

                _ ->
                  count = length(selected_keywords)
                  noun = if count == 1, do: "chip", else: "chips"
                  "Queued #{count} keyword #{noun} for bulk generation."
              end

            {:noreply,
             socket
             |> assign(:bulk_generate_modal, nil)
             |> assign(:bulk_keywords_form, bulk_keywords_form())
             |> assign(:bulk_keywords_selected, [])
             |> assign(
               :content_schedules,
               load_content_schedules(socket.assigns.workspace_id, site.id)
             )
             |> put_flash(:info, flash_message)}

          {:error, reason} ->
            raise "failed to queue bulk keywords: #{inspect(reason)}"
        end
      else
        {:noreply, assign(socket, :bulk_keywords_form, bulk_keywords_form(params, :validate))}
      end
    end
  end

  def handle_event("change_bulk_youtube", %{"bulk_youtube" => params}, socket) do
    if bulk_generate_surface?(socket) do
      {:noreply, assign(socket, :bulk_youtube_form, bulk_batch_youtube_form(params, :validate))}
    else
      {:noreply, assign(socket, :bulk_youtube_form, bulk_youtube_form(params, :validate))}
    end
  end

  def handle_event("queue_bulk_youtube", %{"bulk_youtube" => params}, socket) do
    if bulk_generate_surface?(socket) do
      changeset = BulkGenerateBatchYoutubeForm.changeset(%BulkGenerateBatchYoutubeForm{}, params)

      if changeset.valid? do
        site = current_site!(socket)

        case Service.generate_bulk_youtube_drafts(
               %{workspace_id: socket.assigns.workspace_id, user_id: socket.assigns.user_id},
               Map.put(params, "site_id", site.id)
             ) do
          {:ok, result} ->
            {:noreply,
             socket
             |> assign(:bulk_generate_modal, nil)
             |> assign(:bulk_youtube_form, bulk_batch_youtube_form())
             |> assign(:bulk_generation_result, result)
             |> put_flash(:info, "Generated #{result.article_count} drafts from YouTube.")}

          {:error, reason} ->
            raise "failed to generate bulk youtube drafts: #{inspect(reason)}"
        end
      else
        {:noreply, assign(socket, :bulk_youtube_form, bulk_batch_youtube_form(params, :validate))}
      end
    else
      changeset = BulkGenerateYoutubeForm.changeset(%BulkGenerateYoutubeForm{}, params)

      if changeset.valid? do
        site = current_site!(socket)
        urls = bulk_youtube_urls(params)

        case YouTubeKeywordExtractor.extract(Map.get(params, "urls")) do
          {:ok, keywords} ->
            cadence = bulk_schedule_cadence(params)

            case Service.create_schedule(%{workspace_id: socket.assigns.workspace_id}, %{
                   "site_id" => site.id,
                   "source_type" => "youtube",
                   "source_config_json" => %{"source_urls" => urls, "keywords" => keywords},
                   "cadence" => cadence,
                   "max_per_run" => 1,
                   "target_status" => "draft",
                   "enabled" => true
                 }) do
              {:ok, _schedule} ->
                {:noreply,
                 socket
                 |> assign(:bulk_generate_modal, nil)
                 |> assign(:bulk_youtube_form, bulk_youtube_form())
                 |> assign(
                   :content_schedules,
                   load_content_schedules(socket.assigns.workspace_id, site.id)
                 )
                 |> put_flash(
                   :info,
                   "YouTube batch queued with extracted keywords. Keywords: #{Enum.join(keywords, ", ")}."
                 )}

              {:error, reason} ->
                raise "failed to queue bulk youtube batch: #{inspect(reason)}"
            end

          {:error, reason} ->
            raise "failed to extract youtube keywords: #{inspect(reason)}"
        end
      else
        {:noreply, assign(socket, :bulk_youtube_form, bulk_youtube_form(params, :validate))}
      end
    end
  end

  def handle_event("open_gsc_connect_modal", _params, socket) do
    site = current_site!(socket)
    params = gsc_connect_defaults(site)

    {:noreply,
     socket
     |> assign(:gsc_connect_open, true)
     |> assign(:gsc_connect_step, "domains")
     |> assign(:gsc_connect_form, gsc_connect_form(params))
     |> assign(:gsc_properties, load_gsc_properties(site.id))}
  end

  def handle_event("close_gsc_connect_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:gsc_connect_open, false)
     |> assign(:gsc_connect_step, nil)
     |> assign(:gsc_connect_form, gsc_connect_form())}
  end

  def handle_event("change_gsc_connect", %{"gsc_connect" => params}, socket) do
    {:noreply, assign(socket, :gsc_connect_form, gsc_connect_form(params, :validate))}
  end

  def handle_event("back_gsc_connect_step", _params, socket) do
    {:noreply, assign(socket, :gsc_connect_step, "domains")}
  end

  def handle_event("next_gsc_connect_step", %{"gsc_connect" => params}, socket) do
    changeset = GscConnectForm.changeset(%GscConnectForm{}, params)

    if changeset.valid? do
      {:noreply,
       socket
       |> assign(:gsc_connect_step, "review")
       |> assign(:gsc_connect_form, gsc_connect_form(params))}
    else
      {:noreply, assign(socket, :gsc_connect_form, gsc_connect_form(params, :validate))}
    end
  end

  def handle_event("connect_gsc", %{"gsc_connect" => params}, socket) do
    site = current_site!(socket)
    changeset = GscConnectForm.changeset(%GscConnectForm{}, params)

    if changeset.valid? do
      properties = selected_gsc_properties(params)

      case Repo.transaction(fn ->
             case connect_gsc_properties(socket.assigns.workspace_id, site.id, properties) do
               :ok ->
                 case Service.gsc_sync(%{workspace_id: socket.assigns.workspace_id}, site.id) do
                   {:ok, sync_result} -> sync_result
                   {:error, reason} -> Repo.rollback(reason)
                 end

               {:error, reason} ->
                 Repo.rollback(reason)
             end
           end) do
        {:ok, _sync_result} ->
          {:noreply,
           socket
           |> assign(:gsc_connect_open, false)
           |> assign(:gsc_connect_step, nil)
           |> assign(:gsc_connect_form, gsc_connect_form())
           |> assign(:gsc_properties, load_gsc_properties(site.id))
           |> assign(
             :analytics_summary,
             load_analytics_summary(socket.assigns.workspace_id, site.id)
           )
           |> put_flash(
             :info,
             "Connected #{length(properties)} Search Console #{if length(properties) == 1, do: "property", else: "properties"}."
           )}

        {:error, reason} ->
          {:noreply, put_flash(socket, :error, gsc_connect_error_message(reason))}
      end
    else
      {:noreply,
       socket
       |> assign(:gsc_connect_step, "domains")
       |> assign(:gsc_connect_form, gsc_connect_form(params, :validate))}
    end
  end

  def handle_event("run_visibility_scan", _params, socket) do
    site = current_site!(socket)

    case SiteScans.refresh_visibility!(socket.assigns.workspace_id, site.id) do
      {:ok, _scan_result} ->
        visibility_result = load_visibility_result(socket.assigns.workspace_id, site.id)

        case visibility_result do
          %{latest_scan_at: %DateTime{}} ->
            {:noreply,
             socket
             |> assign(:visibility_result, visibility_result)
             |> put_flash(:info, "Visibility scan completed.")}

          _other ->
            raise "visibility scan completed but no verified results were found"
        end

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, visibility_scan_error_message(reason))}
    end
  end

  def handle_event("save_integration", %{"integration" => params}, socket) do
    site = current_site!(socket)

    provider =
      Map.get(socket.assigns.route_params, "provider") ||
        raise("integration save requires provider")

    changeset = IntegrationForm.changeset(%IntegrationForm{}, params, provider)

    if changeset.valid? do
      case Service.connect_integration(
             %{workspace_id: socket.assigns.workspace_id},
             site.id,
             provider,
             integration_submit_params(params, provider)
           ) do
        {:ok, _connection} ->
          {:noreply,
           socket
           |> assign(:integration_form, integration_form(params, nil, provider))
           |> put_flash(:info, "Integration saved and tested.")}

        {:error, reason} ->
          raise "failed to save integration: #{inspect(reason)}"
      end
    else
      {:noreply, assign(socket, :integration_form, integration_form(params, :validate, provider))}
    end
  end

  def handle_event("toggle_schedule_enabled", %{"schedule_id" => schedule_id}, socket) do
    site = current_site!(socket)
    context = %{workspace_id: socket.assigns.workspace_id}

    schedule =
      case Service.list_schedules(context, %{"site_id" => site.id}) do
        {:ok, %{schedules: schedules}} ->
          Enum.find(schedules, fn item -> item.id == schedule_id end) ||
            raise("failed to toggle schedule: schedule not found")

        {:error, reason} ->
          raise "failed to load schedules: #{inspect(reason)}"
      end

    result =
      case Map.get(schedule, :enabled, false) do
        true ->
          Service.pause_schedule(context, schedule_id)

        false ->
          Service.update_schedule(context, schedule_id, %{
            "enabled" => true,
            "next_run_at" =>
              Service.schedule_next_run_at(
                Map.get(schedule, :cadence) || Map.get(schedule, "cadence")
              )
          })
      end

    case result do
      {:ok, _schedule} ->
        {:noreply,
         socket
         |> refresh_content_schedules(site)
         |> put_flash(
           :info,
           if(Map.get(schedule, :enabled, false),
             do: "Schedule paused.",
             else: "Schedule enabled."
           )
         )}

      {:error, reason} ->
        raise "failed to toggle schedule: #{inspect(reason)}"
    end
  end

  def handle_event("run_micro_tool", params, socket) do
    tool_slug =
      Map.get(socket.assigns.route_params, "slug") || raise("micro tool run requires slug")

    case Service.run_micro_tool(
           %{
             workspace_id: socket.assigns.workspace_id,
             user_id: socket.assigns.user_id || raise("dashboard session is missing user_id")
           },
           tool_slug,
           params
         ) do
      {:ok, result} ->
        {:noreply,
         socket
         |> assign(:tool_result, result)
         |> put_flash(:info, "Tool executed.")}

      {:error, {:not_implemented, slug}} ->
        {:noreply,
         socket
         |> put_flash(:error, "Micro tool #{slug} is not implemented yet.")}

      {:error, reason} ->
        raise "failed to run micro tool: #{inspect(reason)}"
    end
  end

  def handle_event("select_theme", %{"theme_slug" => slug}, socket)
      when slug in ["organic", "highway", "brute", "transact"] do
    {:noreply, assign(socket, :theme_slug, slug)}
  end

  def handle_event("save_theme_config", %{"theme_config" => params}, socket) do
    site_id = current_site_id!(socket)
    raw = Map.drop(params, ["_csrf_token", "_target"])

    changeset = ThemeConfigForm.changeset(%ThemeConfigForm{}, raw)

    if changeset.valid? do
      nav_links =
        raw
        |> Map.get("nav_links_csv", "")
        |> String.split(",")
        |> Enum.map(&String.trim/1)
        |> Enum.reject(&(&1 == ""))
        |> Enum.map(fn label -> %{"label" => label, "href" => "#"} end)

      social_links =
        [
          %{"platform" => "Instagram", "href" => Map.get(raw, "instagram_href", "")},
          %{"platform" => "Pinterest", "href" => Map.get(raw, "pinterest_href", "")}
        ]
        |> Enum.reject(fn %{"href" => h} -> h == "" end)

      theme_slug = Map.get(raw, "theme_slug", "organic")

      config =
        raw
        |> Map.drop(["nav_links_csv", "instagram_href", "pinterest_href", "theme_slug"])
        |> Map.put("nav_links", nav_links)
        |> Map.put("social_links", social_links)

      case Themes.upsert_theme_hosting(site_id, theme_slug, config) do
        {:ok, _} ->
          {:noreply,
           socket
           |> put_flash(:info, "Theme saved!")
           |> assign(:theme_slug, theme_slug)
           |> assign(:theme_config_form, theme_config_form(raw, theme_slug))}

        {:error, :site_not_found} ->
          {:noreply, put_flash(socket, :error, "Site not found.")}

        {:error, _changeset} ->
          {:noreply, put_flash(socket, :error, "Failed to save theme.")}
      end
    else
      {:noreply,
       socket
       |> assign(
         :theme_config_form,
         theme_config_form(raw, Map.get(raw, "theme_slug", "organic"), :validate)
       )}
    end
  end

  def handle_event("verify_domain", %{"domain_id" => domain_id}, socket) do
    workspace_id = socket.assigns.workspace_id

    with {:ok, domain} <-
           Ash.get(
             AutopublishAi.Content.Resources.CustomDomain,
             domain_id,
             domain: AutopublishAi.Content,
             tenant: workspace_id
           ),
         {:ok, _updated_domain} <- start_domain_verification(domain, workspace_id) do
      {:noreply,
       socket
       |> refresh_domain_surface_state()
       |> put_flash(:info, "DNS verification started — the status will update automatically.")}
    else
      {:error, reason} ->
        Logger.warning("[verify_domain] failed for domain_id=#{domain_id}: #{inspect(reason)}")

        {:noreply,
         socket
         |> refresh_domain_surface_state()
         |> put_flash(:error, "Could not start verification. Please try again.")}
    end
  end

  def handle_event("remove_domain", %{"domain_id" => domain_id}, socket) do
    workspace_id = socket.assigns.workspace_id

    with {:ok, domain} <-
           Ash.get(
             AutopublishAi.Content.Resources.CustomDomain,
             domain_id,
             domain: AutopublishAi.Content,
             tenant: workspace_id
           ),
         :ok <-
           Ash.destroy(
             domain,
             domain: AutopublishAi.Content,
             tenant: workspace_id
           ) do
      {:noreply,
       socket
       |> refresh_domain_surface_state()
       |> put_flash(:info, "Domain removed.")}
    else
      {:error, reason} ->
        Logger.warning("[remove_domain] failed for domain_id=#{domain_id}: #{inspect(reason)}")

        {:noreply,
         socket
         |> refresh_domain_surface_state()
         |> put_flash(:error, "Could not remove domain. Please try again.")}
    end
  end

  @spec domain_create_attrs(String.t(), String.t(), String.t(), String.t(), String.t() | nil) ::
          map()
  defp domain_create_attrs(site_id, workspace_id, domain, dns_provider, nil) do
    %{
      site_id: site_id,
      workspace_id: workspace_id,
      tenant: workspace_id,
      domain: domain,
      dns_provider: dns_provider
    }
  end

  defp domain_create_attrs(site_id, workspace_id, domain, dns_provider, cloudflare_zone_id) do
    %{
      site_id: site_id,
      workspace_id: workspace_id,
      tenant: workspace_id,
      domain: domain,
      dns_provider: dns_provider,
      cloudflare_zone_id: cloudflare_zone_id
    }
  end

  @spec start_domain_verification(map(), String.t()) :: {:ok, map()} | {:error, term()}
  defp start_domain_verification(domain, workspace_id) do
    %{"domain_id" => domain.id, "workspace_id" => workspace_id}
    |> AutopublishAi.Workers.DomainVerificationWorker.new()
    |> Oban.insert()
    |> case do
      {:ok, _job} ->
        Ash.update(
          Ash.Changeset.for_update(domain, :mark_verifying, %{},
            domain: AutopublishAi.Content,
            tenant: workspace_id
          )
        )

      {:error, reason} ->
        {:error, reason}
    end
  end

  @impl true
  def handle_async(:generate_draft, {:ok, {:ok, updated_article}}, socket) do
    complete_article_generation(socket, updated_article, "Draft generated.")
  end

  @impl true
  def handle_async(:generate_draft, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:generation_status, nil)
     |> put_flash(:error, article_generation_error_message("Draft generation", reason))
     |> maybe_clear_auto_generate_query()}
  end

  @impl true
  def handle_async(:rewrite_article, {:ok, {:ok, updated_article}}, socket) do
    complete_article_generation(socket, updated_article, "Article rewritten.")
  end

  @impl true
  def handle_async(:rewrite_article, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:generation_status, nil)
     |> put_flash(:error, article_generation_error_message("Article rewrite", reason))}
  end

  @impl true
  def handle_async(:seo_pass, {:ok, {:ok, updated_article}}, socket) do
    complete_article_generation(socket, updated_article, "Optimization pass complete.")
  end

  @impl true
  def handle_async(:seo_pass, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:generation_status, nil)
     |> put_flash(:error, article_generation_error_message("Optimization pass", reason))}
  end

  @impl true
  def handle_async(:generate_draft, {:exit, reason}, _socket) do
    raise "failed to generate draft: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:rewrite_article, {:exit, reason}, _socket) do
    raise "failed to rewrite article: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:seo_pass, {:exit, reason}, _socket) do
    raise "failed to run optimization pass: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:site_onboarding_scrape, {:ok, {:ok, result}}, socket) do
    workspace_id = socket.assigns.workspace_id

    {:noreply,
     socket
     |> assign(:site, result.site)
     |> assign(:site_onboarding_status, "completed")
     |> assign(:site_onboarding_preview, result.preview_markdown)
     |> assign(:site_onboarding_error, nil)
     |> assign(
       :site_onboarding_form,
       site_onboarding_form(%{"landing_page_url" => result.site.landing_page_url || ""})
     )
     |> assign(:site_settings_form, site_settings_form_for_site(result.site))
     |> put_flash(:info, "Landing page scraped and stored for brand keyword research.")
     |> assign_page_title()
     |> maybe_start_keyword_research()
     |> start_async(:site_insight_refresh, fn ->
       SiteScans.refresh_site!(workspace_id, result.site.id)
     end)}
  end

  @impl true
  def handle_async(:site_brand_regen, {:ok, {:ok, result}}, socket) do
    workspace_id = socket.assigns.workspace_id

    {:noreply,
     socket
     |> assign(:site, result.site)
     |> assign(:site_onboarding_status, "completed")
     |> assign(:site_onboarding_preview, result.preview_markdown)
     |> assign(:site_onboarding_error, nil)
     |> assign(:site_settings_form, site_settings_form_for_site(result.site))
     |> put_flash(:info, "Brand profile regenerated from the updated website URL.")
     |> assign_page_title()
     |> maybe_start_keyword_research()
     |> start_async(:site_insight_refresh, fn ->
       SiteScans.refresh_site!(workspace_id, result.site.id)
     end)}
  end

  @impl true
  def handle_async(:billing_portal, {:ok, {:ok, %{portal_url: portal_url}}}, socket) do
    {:noreply, redirect(socket, external: portal_url)}
  end

  @impl true
  def handle_async(:billing_checkout, {:ok, {:ok, %{checkout_url: checkout_url}}}, socket) do
    {:noreply, redirect(socket, external: checkout_url)}
  end

  @impl true
  def handle_async(:site_onboarding_scrape, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:site_onboarding_status, "error")
     |> assign(:site_onboarding_error, inspect(reason))
     |> put_flash(:error, site_onboarding_error_message(reason))}
  end

  @impl true
  def handle_async(:site_insight_refresh, {:ok, %{brand_analysis: _brand_analysis}}, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_async(:site_insight_refresh, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> put_flash(:error, "Automated site scans failed: #{inspect(reason)}")}
  end

  @impl true
  def handle_async(:keyword_research_page, {:ok, {:ok, result}}, socket) do
    {:noreply,
     socket
     |> assign(:keyword_results_loading, false)
     |> assign(:keyword_results, result.rows)
     |> assign(:keyword_page_number, result.page_number)
     |> assign(
       :keyword_research_form,
       keyword_research_form(socket.assigns.keyword_research_params)
     )}
  end

  @impl true
  def handle_async(:keyword_research_page, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:keyword_results_loading, false)
     |> put_flash(:error, keyword_research_error_message(reason))}
  end

  @impl true
  def handle_async(:billing_portal, {:ok, {:error, reason}}, _socket) do
    raise "failed to open billing portal: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:billing_checkout, {:ok, {:error, reason}}, _socket) do
    raise "failed to start checkout: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:site_onboarding_scrape, {:exit, reason}, socket) do
    {:noreply,
     socket
     |> assign(:site_onboarding_status, "error")
     |> assign(:site_onboarding_error, inspect(reason))
     |> put_flash(:error, "Landing page scrape failed.")}
  end

  @impl true
  def handle_async(:site_insight_refresh, {:exit, reason}, socket) do
    {:noreply,
     socket
     |> put_flash(:error, "Automated site scans failed: #{inspect(reason)}")}
  end

  @impl true
  def handle_async(:keyword_research_page, {:exit, reason}, socket) do
    {:noreply,
     socket
     |> assign(:keyword_results_loading, false)
     |> put_flash(:error, keyword_research_error_message(reason))}
  end

  @impl true
  def handle_async(:billing_portal, {:exit, reason}, _socket) do
    raise "failed to open billing portal: #{inspect(reason)}"
  end

  @impl true
  def handle_async(:billing_checkout, {:exit, reason}, _socket) do
    raise "failed to start checkout: #{inspect(reason)}"
  end

  @spec article_generation_error_message(String.t(), term()) :: String.t()
  defp article_generation_error_message(prefix, {:openrouter_http_error, 402, body}) do
    provider_message = brand_keyword_provider_message(body)
    normalized_message = String.downcase(provider_message || "")

    cond do
      brand_keyword_credit_error?(normalized_message) ->
        "#{prefix} failed: OpenRouter credits are exhausted."

      is_binary(provider_message) ->
        "#{prefix} failed: OpenRouter returned HTTP 402. #{provider_message}."

      true ->
        "#{prefix} failed: OpenRouter returned HTTP 402."
    end
  end

  defp article_generation_error_message(prefix, :missing_openrouter_api_key) do
    "#{prefix} needs an OpenRouter connection."
  end

  defp article_generation_error_message(prefix, :seo_pass_requires_more_than_100_words) do
    "#{prefix} needs more than 100 words."
  end

  defp article_generation_error_message(prefix, reason) do
    "#{prefix} failed: #{inspect(reason)}"
  end

  @impl true
  @spec handle_info(term(), Phoenix.LiveView.Socket.t()) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  def handle_info({:domain_status_updated, updated_domain}, socket) do
    updated_domains =
      Enum.map(socket.assigns[:custom_domains] || [], fn d ->
        if d.id == updated_domain.id, do: updated_domain, else: d
      end)

    flash_msg =
      case updated_domain.status do
        "active" ->
          "#{updated_domain.domain} is now live and secured with SSL."

        "failed" ->
          "DNS verification failed for #{updated_domain.domain}. Check your CNAME record."

        _ ->
          nil
      end

    socket = assign(socket, :custom_domains, updated_domains)

    socket =
      if flash_msg do
        flash_type = if updated_domain.status == "active", do: :info, else: :error
        put_flash(socket, flash_type, flash_msg)
      else
        socket
      end

    {:noreply, socket}
  end

  @impl true
  def handle_info({:start_article_auto_generate, article_id}, socket) do
    case Map.get(socket.assigns, :auto_generate_article_id) do
      ^article_id ->
        {:noreply,
         socket
         |> assign(:auto_generate_article_id, nil)
         |> start_article_generation(article_id, %{})}

      _ ->
        {:noreply, socket}
    end
  end

  def handle_info(_msg, socket), do: {:noreply, socket}

  @impl true
  @spec render(map()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns) do
    ~H"""
    <div class="db-layout type-body">
      <.db_sidebar nav={@sidebar_nav} current_page={@page} site_id={@site_id} sites={@sites} workspace={@workspace} />
      <div class="db-main">
        <.db_upgrade_banner site_id={@site_id} />
        <main class="db-content">
          <%= case @page do %>
            <% :overview -> %><.page_overview />
            <% :sites -> %><.page_sites sites={@sites} />
            <% :new_site -> %><.page_new_site create_site_form={@create_site_form} />
            <% :site_detail -> %><.page_site_detail site={@site} site_id={@site_id} route_params={@route_params} site_settings_tab={@site_settings_tab} site_settings_form={@site_settings_form} theme_config={@theme_config} theme_config_form={@theme_config_form} theme_slug={@theme_slug} />
            <% p when p in [:keyword_research, :site_keyword_research] -> %><.page_keyword_research site={@site} site_id={@site_id} keyword_results={@keyword_results} keyword_research_form={@keyword_research_form} keyword_page_number={@keyword_page_number} keyword_results_loading={@keyword_results_loading} />
            <% p when p in [:articles, :site_articles] -> %><.page_articles site_id={@site_id} route_params={@route_params} articles={@articles} />
            <% p when p in [:new_article, :site_new_article] -> %><.page_new_article site_id={@site_id} site={@site} workspace={@workspace} article_form={@article_form} article_keyword_results={@article_keyword_results} article_keyword_page_number={@article_keyword_page_number} article_selected_keywords={@article_selected_keywords} />
            <% p when p in [:article_detail, :site_article_detail] -> %><.page_article_detail route_params={@route_params} site_id={@site_id} workspace={@workspace} workspace_settings={@workspace_settings} article={@article} article_versions={@article_versions} socket={@socket} />
            <% p when p in [:youtube_to_blog, :site_youtube_to_blog] -> %><.page_youtube_to_blog site_id={@site_id} youtube_form={@youtube_form} youtube_articles={@youtube_articles} youtube_article_page_number={@youtube_article_page_number} youtube_article_next_page={@youtube_article_next_page} />
            <% p when p in [:auto_blogging, :site_auto_blogging] -> %><.page_auto_blogging site_id={@site_id} workspace={@workspace} article_form={@article_form} content_schedules={@content_schedules} bulk_generate_modal={@bulk_generate_modal} bulk_keywords_form={@bulk_keywords_form} bulk_keywords_selected={@bulk_keywords_selected} bulk_keyword_pool={@bulk_keyword_pool} bulk_youtube_form={@bulk_youtube_form} />
            <% p when p in [:ai_visibility, :site_ai_visibility] -> %><.page_ai_visibility site_id={@site_id} visibility_result={@visibility_result} />
            <% p when p in [:analytics, :site_analytics] -> %><.page_analytics site={@site} site_id={@site_id} analytics_summary={@analytics_summary} gsc_properties={@gsc_properties} socket={@socket} />
            <% p when p in [:brand_analysis, :site_brand_analysis] -> %><.page_brand_analysis site_id={@site_id} brand_analysis_result={@brand_analysis_result} brand_analysis_runs={@brand_analysis_runs} socket={@socket} />
            <% p when p in [:site_inspector, :site_site_inspector] -> %><.page_site_inspector site_id={@site_id} site_inspector_result={@site_inspector_result} />
            <% p when p in [:micro_tools, :site_micro_tools] -> %><.page_micro_tools tools={@micro_tools} tool_filter={@tool_filter} site_id={@site_id} />
            <% p when p in [:micro_tool_detail, :site_micro_tool_detail] -> %><.page_micro_tool_detail tools={@micro_tools} route_params={@route_params} site_id={@site_id} tool_result={@tool_result} />
            <% :integrations -> %><.page_integrations integrations={@integrations} site_id={@site_id} />
            <% p when p in [:site_integrations] -> %><.page_integrations integrations={@integrations} site_id={@site_id} />
            <% p when p in [:integration_detail, :site_integration_detail] -> %><.page_integration_detail integration_form={@integration_form} integrations={@integrations} route_params={@route_params} site_id={@site_id} />
            <% p when p in [:bulk_generate, :site_bulk_generate] -> %><.page_bulk_generate site_id={@site_id} workspace={@workspace} article_form={@article_form} bulk_generate_modal={@bulk_generate_modal} bulk_keywords_form={@bulk_keywords_form} bulk_keywords_selected={@bulk_keywords_selected} bulk_keyword_pool={@bulk_keyword_pool} bulk_youtube_form={@bulk_youtube_form} bulk_generation_result={@bulk_generation_result} />
            <% :site_domains -> %><.page_site_domains site_id={@site_id} site={@site} workspace={@workspace} custom_domains={@custom_domains} domain_entitlement={@domain_entitlement} domain_wizard_step={@domain_wizard_step} domain_wizard_form={@domain_wizard_form} domain_wizard_result={@domain_wizard_result} />
            <% :billing -> %><.page_billing billing_period={@billing_period} site_id={@site_id} workspace={@workspace} billing_summary={@billing_summary} />
            <% :team -> %><.page_team team_invite_open={@team_invite_open} team_invite_form={@team_invite_form} team_members={@team_members} pending_team_invites={@pending_team_invites} seat_summary={@seat_summary} />
            <% :settings -> %><.page_settings settings_tab={@settings_tab} integrations={@integrations} site_id={@site_id} workspace={@workspace} workspace_settings={@workspace_settings} workspace_settings_form={@workspace_settings_form} />
          <% end %>
        </main>
      </div>
      <.db_onboarding_modal :if={Enum.empty?(@sites) and @page != :new_site} create_site_form={@create_site_form} />
      <.db_site_onboarding_modal
        :if={site_onboarding_required?(@site)}
        site={@site}
        site_onboarding_form={@site_onboarding_form}
        site_onboarding_status={@site_onboarding_status}
        site_onboarding_preview={@site_onboarding_preview}
        site_onboarding_error={@site_onboarding_error}
      />
      <.db_gsc_connect_modal
        :if={@gsc_connect_open}
        site={@site}
        gsc_connect_form={@gsc_connect_form}
        gsc_connect_step={@gsc_connect_step}
        gsc_properties={@gsc_properties}
      />
    </div>
    """
  end

  # ─── Sidebar ─────────────────────────────────────────────────────────────────

  attr :nav, :list, required: true
  attr :current_page, :atom, required: true
  attr :site_id, :string, default: nil
  attr :sites, :list, default: []
  attr :workspace, :map, required: true

  defp db_sidebar(assigns) do
    sites = Map.get(assigns, :sites) || []

    assigns =
      assigns
      |> assign(:selected_site_label, site_label(assigns.site_id, sites))
      |> assign(:site_selector_sites, sites)
      |> assign(:sidebar_upgrade_cta, sidebar_upgrade_cta(assigns.workspace, assigns.site_id))

    ~H"""
    <aside class="db-sidebar type-body">
      <div class="db-sidebar__logo-row">
        <span class="auth-card__mark" aria-hidden="true"></span>
        <span class="db-sidebar__logo-text type-display">AutoPublish AI</span>
      </div>

      <nav class="db-sidebar__nav">
        <%= for group <- @nav do %>
          <div class="db-sidebar__group">
            <p class="db-sidebar__group-label type-mono"><%= group.group %></p>
            <%= for item <- group.items do %>
              <% href = sidebar_href(item, @site_id) %>
              <% active = sidebar_active?(item, @current_page) %>
              <.link
                class={"db-sidebar__link#{if active, do: " db-sidebar__link--active", else: ""}"}
                navigate={href}
              >
                <.db_icon name={item.icon} />
                <span class="db-sidebar__link-label"><%= item.label %></span>
                <%= if Map.get(item, :chevron) do %>
                  <span class="db-sidebar__link-chevron">›</span>
                <% end %>
              </.link>
            <% end %>
          </div>
        <% end %>
      </nav>

      <div class="db-sidebar__usage">
        <div class="db-sidebar__upgrade-wrapper">
          <div class="db-sidebar__upgrade-card">
            <.link class="db-sidebar__upgrade-cta" navigate={@sidebar_upgrade_cta.href}>
              <span class="db-sidebar__upgrade-cta-headline"><%= @sidebar_upgrade_cta.label %></span>
              <span class="db-sidebar__upgrade-copy"><%= @sidebar_upgrade_cta.copy %></span>
            </.link>
          </div>
        </div>
      </div>
      <div class="db-sidebar__footer">
        <div id="user-profile-menu" class="db-sidebar__user-menu">
          <button
            class="db-sidebar__user-row db-sidebar__user-row--trigger"
            type="button"
            popovertarget="dashboard-profile-popover"
            popovertargetaction="toggle"
          >
            <div class="db-sidebar__avatar"><%= String.first(@workspace.name) |> String.upcase() %></div>
            <div class="db-sidebar__user-info">
              <strong class="type-ui">{@workspace.name}</strong>
              <span>{@selected_site_label}</span>
            </div>
          </button>

          <div id="dashboard-profile-popover" class="db-sidebar__user-menu-content" popover data-side="right">
            <div class="db-sidebar__user-menu-profile">
              <div class="db-sidebar__avatar db-sidebar__avatar--lg"><%= String.first(@workspace.name) |> String.upcase() %></div>
              <div class="db-sidebar__user-menu-profile-copy">
                <span class="db-sidebar__user-menu-kicker type-mono">Current workspace</span>
                <strong class="type-ui">{@workspace.name}</strong>
                <span class="db-sidebar__user-menu-plan"><%= String.capitalize(@workspace.plan_key) %> plan · {@selected_site_label}</span>
                <div class="db-sidebar__user-menu-meta">
                  <span class="db-sidebar__user-menu-domain"><%= current_site_managed_domain(@site_id, @site_selector_sites) %></span>
                  <span class="db-sidebar__user-menu-count"><%= length(@site_selector_sites) %> sites</span>
                </div>
              </div>
            </div>

            <div class="db-sidebar__user-menu-section">
              <p class="db-sidebar__group-label type-mono">Account</p>
            </div>
            <div class="db-sidebar__user-menu-actions">
              <.link
                class={account_popover_button_class(:sites, @current_page)}
                navigate={dashboard_path(@site_id, :sites)}
              >
                <span class="db-sidebar__popover-btn-icon">
                  <.db_icon name="globe" />
                </span>
                <span class="db-sidebar__popover-btn-copy">
                  <strong>Sites</strong>
                  <span>Switch active site</span>
                </span>
              </.link>
              <.link
                :if={@site_id}
                class={account_popover_button_class(:site_domains, @current_page)}
                navigate={dashboard_path(@site_id, :site_domains)}
              >
                <span class="db-sidebar__popover-btn-icon">
                  <.db_icon name="globe" />
                </span>
                <span class="db-sidebar__popover-btn-copy">
                  <strong>Domains</strong>
                  <span>Connect custom domains</span>
                </span>
              </.link>
              <.link
                class={account_popover_button_class(:team, @current_page)}
                navigate={dashboard_path(@site_id, :team)}
              >
                <span class="db-sidebar__popover-btn-icon">
                  <.db_icon name="users" />
                </span>
                <span class="db-sidebar__popover-btn-copy">
                  <strong>Team</strong>
                  <span>Manage workspace access</span>
                </span>
              </.link>
              <.link
                class={account_popover_button_class(:settings, @current_page)}
                navigate={dashboard_path(@site_id, :settings)}
              >
                <span class="db-sidebar__popover-btn-icon">
                  <.db_icon name="settings" />
                </span>
                <span class="db-sidebar__popover-btn-copy">
                  <strong>Settings</strong>
                  <span>Brand, workspace, and profile</span>
                </span>
              </.link>
              <.link
                class={account_popover_button_class(:billing, @current_page)}
                navigate={dashboard_path(@site_id, :billing)}
              >
                <span class="db-sidebar__popover-btn-icon">
                  <.db_icon name="credit-card" />
                </span>
                <span class="db-sidebar__popover-btn-copy">
                  <strong>Subscription</strong>
                  <span>Billing and seat limits</span>
                </span>
              </.link>
            </div>

            <div class="db-sidebar__user-menu-section">
              <p class="db-sidebar__group-label type-mono">Switch site</p>
            </div>

            <div class="db-sidebar__user-menu-links">
              <.link
                :for={site <- @site_selector_sites}
                navigate={dashboard_path(site, :articles)}
                class={[
                  "db-sidebar__link",
                  "db-sidebar__user-menu-site-link",
                  selected_site_item_class(site, @site_id)
                ]}
              >
                <span><%= site.name %></span>
                <span class="db-sidebar__user-menu-site"><%= site_domain(site) %></span>
                <span class="db-sidebar__user-menu-site db-sidebar__user-menu-site--secondary"><%= Map.get(site, :primary_domain) %></span>
              </.link>
            </div>
          </div>
        </div>
      </div>
    </aside>
    """
  end

  defp sidebar_href(%{page: page, site_pages: site_pages}, site_id)
       when site_id != nil and site_pages != [] do
    dashboard_path(site_id, page)
  end

  defp sidebar_href(%{page: page}, _site_id), do: dashboard_path(nil, page)

  @spec account_popover_button_class(atom(), atom()) :: String.t()
  defp account_popover_button_class(page, page),
    do: "db-sidebar__popover-btn db-sidebar__popover-btn--active"

  defp account_popover_button_class(_page, _current_page),
    do: "db-sidebar__popover-btn"

  @spec site_label(String.t() | nil, list()) :: String.t()
  defp site_label(nil, _sites), do: "No site selected"

  defp site_label(site_id, sites) do
    case Enum.find(sites, fn site -> Map.get(site, :slug) == site_id end) do
      nil -> "Unknown site"
      %{name: name} -> name
    end
  end

  @spec site_domain(map()) :: String.t() | nil
  defp site_domain(%Site{} = site), do: managed_blog_domain(site)

  defp site_domain(%{slug: slug}) when is_binary(slug) and slug != "" do
    "#{slug}.autopublishai.com"
  end

  defp site_domain(site), do: raise("site slug is missing for dashboard label: #{inspect(site)}")

  @spec current_site_managed_domain(String.t() | nil, list()) :: String.t()
  defp current_site_managed_domain(nil, _sites), do: "No active site selected"

  defp current_site_managed_domain(site_id, sites) do
    case Enum.find(sites, fn site -> Map.get(site, :slug) == site_id end) do
      nil -> "Unknown hosted domain"
      site -> site_domain(site)
    end
  end

  @spec selected_site_item_class(map(), String.t() | nil) :: String.t()
  defp selected_site_item_class(%{slug: site_slug}, site_slug),
    do: "db-sidebar__user-menu-site-link--active"

  defp selected_site_item_class(_site, _current_site_id),
    do: ""

  @spec sidebar_upgrade_cta(map(), String.t() | nil) :: %{
          href: String.t(),
          label: String.t(),
          copy: String.t()
        }
  defp sidebar_upgrade_cta(workspace, site_id) do
    case Map.get(workspace, :plan_key) do
      "free" ->
        %{
          href: dashboard_path(site_id, :billing),
          label: "Upgrade to Starter",
          copy: "1 custom domain · 1 seat · 50 AI posts"
        }

      "starter" ->
        %{
          href: dashboard_path(site_id, :billing),
          label: "Upgrade to Pro",
          copy: "Frontier models · $30/site add-ons"
        }

      "pro" ->
        %{
          href: dashboard_path(site_id, :billing),
          label: "Upgrade to Scale",
          copy: "10 sites · 20 seats · $25/site add-ons"
        }

      "scale" ->
        %{
          href: dashboard_path(site_id, :billing),
          label: "Manage add-ons",
          copy: "$25/site adds 100 AI posts and +2 seats"
        }

      other ->
        raise "unknown workspace plan_key: #{inspect(other)}"
    end
  end

  @spec domain_status_badge_class(String.t()) :: String.t()
  defp domain_status_badge_class("active"), do: "db-badge--success"
  defp domain_status_badge_class("failed"), do: "db-badge--danger"
  defp domain_status_badge_class(_status), do: "db-badge--neutral"

  @spec article_status_badge_class(String.t() | nil) :: String.t()
  defp article_status_badge_class("published"), do: "db-badge--success"
  defp article_status_badge_class("draft"), do: "db-badge--neutral"
  defp article_status_badge_class("scheduled"), do: "db-badge--warning"
  defp article_status_badge_class(_status), do: "db-badge--neutral"

  @spec article_source_label(String.t() | nil) :: String.t()
  defp article_source_label("youtube"), do: "YouTube"
  defp article_source_label("keyword"), do: "Keyword"
  defp article_source_label(nil), do: "Unknown"

  defp article_source_label(source_type) do
    source_type
    |> String.replace("_", " ")
    |> String.capitalize()
  end

  @spec format_word_count(integer() | nil) :: String.t()
  defp format_word_count(nil), do: "—"
  defp format_word_count(0), do: "—"
  defp format_word_count(n) when n >= 1000, do: "#{Float.round(n / 1000, 1)}k words"
  defp format_word_count(n), do: "#{n} words"

  @spec seo_score_class(integer() | nil) :: String.t()
  defp seo_score_class(nil), do: "db-stat--muted"
  defp seo_score_class(0), do: "db-stat--muted"
  defp seo_score_class(n) when n >= 70, do: "db-stat--green"
  defp seo_score_class(n) when n >= 40, do: "db-stat--amber"
  defp seo_score_class(_), do: "db-stat--red"

  @spec article_editor_path(%{site_id: String.t(), id: String.t()}) :: String.t()
  defp article_editor_path(article) do
    site_token =
      Map.get(article, :site_slug) || site_route_token_for_article_site(article.site_id)

    dashboard_path(site_token, {:article, article.id})
  end

  @spec sidebar_active?(map(), atom()) :: boolean()
  defp sidebar_active?(%{page: page, site_pages: site_pages}, current_page) do
    current_page == page or current_page in site_pages
  end

  defp sidebar_active?(%{page: page}, current_page), do: current_page == page

  attr :name, :string, required: true

  @spec db_icon(map()) :: Phoenix.LiveView.Rendered.t()

  defp db_icon(assigns) do
    AutopublishAiWeb.LucideIcon.render(assigns, "db-icon")
  end

  # ─── No Site Selected ────────────────────────────────────────────────

  defp db_no_site_selected(assigns) do
    ~H"""
    <div class="db-empty-state">
      <.ui_icon name="construction" class="db-empty-state__icon" />
      <p class="db-empty-state__title">No site selected</p>
      <p class="db-empty-state__body">Create a site to continue.</p>
    </div>
    """
  end

  attr :create_site_form, :any, required: true

  defp db_onboarding_modal(assigns) do
    ~H"""
    <div class="db-onboarding-modal" role="dialog" aria-modal="true" aria-labelledby="db-onboarding-modal__title">
      <div class="db-onboarding-modal__backdrop"></div>
      <div class="db-onboarding-modal__panel">
        <div class="db-state-card__copy db-dark-copy">
          <p class="db-state-card__eyebrow">Onboarding</p>
          <h2 id="db-onboarding-modal__title" class="db-state-card__title">Create your first site</h2>
          <p class="db-state-card__body">Add a site to unlock the dashboard.</p>
        </div>

        <.form for={@create_site_form} class="db-card db-card--form db-onboarding-modal__form" phx-change="change_create_site" phx-submit="create_site">
          <p class="db-label">Site URL</p>
          <input class="db-input" type="text" name={@create_site_form[:primary_domain].name} value={@create_site_form[:primary_domain].value} placeholder="https://yourdomain.com" required />
          <.field_errors field={@create_site_form[:primary_domain]} />

          <p class="db-label">Managed blog subdomain</p>
          <input class="db-input" type="text" name={@create_site_form[:slug].name} value={@create_site_form[:slug].value} placeholder="northstar-editorial" required />
          <.field_errors field={@create_site_form[:slug]} />
          <p class="db-field-hint">Your hosted blog and dashboard links will use <strong><%= (@create_site_form[:slug].value || "your-site") %>.autopublishai.com</strong>.</p>

          <p class="db-label">Site Name</p>
          <input class="db-input" type="text" name={@create_site_form[:name].name} value={@create_site_form[:name].value} placeholder="My Blog" required />
          <.field_errors field={@create_site_form[:name]} />

          <p class="db-label">Publish Platform</p>
          <select class="db-input" name={@create_site_form[:cms_type].name} required>
            <option value="managed" selected={@create_site_form[:cms_type].value == "managed"}>Managed blog (AutoPublish AI)</option>
            <option value="wordpress" selected={@create_site_form[:cms_type].value == "wordpress"}>WordPress</option>
            <option value="ghost" selected={@create_site_form[:cms_type].value == "ghost"}>Ghost</option>
            <option value="shopify" selected={@create_site_form[:cms_type].value == "shopify"}>Shopify</option>
          </select>
          <.field_errors field={@create_site_form[:cms_type]} />

          <div class="db-state-card__actions">
            <.salad_button type="submit" phx-disable-with="Creating site...">Create Site</.salad_button>
          </div>
        </.form>
      </div>
    </div>
    """
  end

  attr :site, :map, required: true
  attr :site_onboarding_form, :any, required: true
  attr :site_onboarding_status, :string, default: nil
  attr :site_onboarding_preview, :string, default: nil
  attr :site_onboarding_error, :string, default: nil

  defp db_site_onboarding_modal(assigns) do
    ~H"""
    <div class="db-onboarding-modal" role="dialog" aria-modal="true" aria-labelledby="db-site-onboarding-modal__title">
      <div class="db-onboarding-modal__backdrop"></div>
      <div class="db-onboarding-modal__panel">
        <div class="db-state-card__copy db-dark-copy">
          <p class="db-state-card__eyebrow">Site onboarding</p>
          <h2 id="db-site-onboarding-modal__title" class="db-state-card__title">Connect the landing page for <%= @site.name %></h2>
          <p class="db-state-card__body">Connect the site page to start keyword research and auto-blogging.</p>
        </div>

        <.form
          for={@site_onboarding_form}
          class="db-card db-card--form db-onboarding-modal__form"
          phx-change="change_site_onboarding"
          phx-submit="run_site_onboarding_scrape"
        >
          <p class="db-label">Landing page URL</p>
          <input class="db-input" type="url" name={@site_onboarding_form[:landing_page_url].name} value={@site_onboarding_form[:landing_page_url].value || @site.landing_page_url} placeholder="https://yourcompany.com" required />

          <div class="db-state-card dashboard-page-live__state-card">
            <p class="db-state-card__eyebrow">Page check status</p>
            <div class="db-status-list">
              <div class="db-status-list__item">
                <div>
                  <div class="db-status-list__label">Current status</div>
                  <div class="db-status-list__note">
                    <%= case @site_onboarding_status do %>
                      <% "scraping" -> %>Checking the page now.
                      <% "error" -> %>The page check failed. Fix the URL and try again.
                      <% _ -> %>Enter the site page to continue.
                    <% end %>
                  </div>
                </div>
                <span class={"db-status-pill #{if @site_onboarding_status == "error", do: "db-status-pill--warning", else: "db-status-pill--neutral"}"}>
                  <%= if @site_onboarding_status == "scraping", do: "Checking", else: "Needed" %>
                </span>
              </div>
            </div>
          </div>

          <%= if @site_onboarding_error do %>
            <p class="db-form-note" role="alert"><%= @site_onboarding_error %></p>
          <% end %>

          <%= if @site_onboarding_preview do %>
            <div class="db-state-card dashboard-page-live__state-card">
              <p class="db-state-card__eyebrow">Page preview</p>
              <pre class="db-empty-state db-empty-state--sm phoenix-shared__pre-wrap"><%= @site_onboarding_preview %></pre>
            </div>
          <% end %>

          <div class="db-state-card__actions">
            <.salad_button type="submit" phx-disable-with="Checking page...">Check page</.salad_button>
          </div>
        </.form>
      </div>
    </div>
    """
  end

  attr :site, :map, required: true
  attr :gsc_connect_form, :any, required: true
  attr :gsc_connect_step, :string, default: "domains"
  attr :gsc_properties, :list, default: []

  defp db_gsc_connect_modal(assigns) do
    ~H"""
    <div class="db-onboarding-modal" role="dialog" aria-modal="true" aria-labelledby="db-gsc-connect-modal__title">
      <button class="db-onboarding-modal__backdrop" type="button" phx-click="close_gsc_connect_modal" aria-label="Close Search Console setup"></button>
      <div class="db-onboarding-modal__panel db-onboarding-modal__panel--wide">
        <div class="db-state-card__copy db-dark-copy">
          <p class="db-state-card__eyebrow">Google Search Console</p>
          <h2 id="db-gsc-connect-modal__title" class="db-state-card__title">Connect the blog domain and the site domain for <%= @site.name %></h2>
          <p class="db-state-card__body">
            Connect both properties so AutoPublish AI can combine managed-blog performance with demand signals from the main site.
          </p>
        </div>

        <div class="db-step-bar db-step-bar--numbered">
          <span class={"db-step " <> if(@gsc_connect_step == "domains", do: "db-step--active", else: "")}><strong>1</strong> Choose domains</span>
          <span class={"db-step " <> if(@gsc_connect_step == "review", do: "db-step--active", else: "")}><strong>2</strong> Review connection</span>
        </div>

        <%= if @gsc_connect_step == "review" do %>
          <.form for={@gsc_connect_form} class="db-card db-card--form db-onboarding-modal__form" phx-submit="connect_gsc">
            <input type="hidden" name={@gsc_connect_form[:site_domain].name} value={@gsc_connect_form[:site_domain].value} />
            <input type="hidden" name={@gsc_connect_form[:blog_domain].name} value={@gsc_connect_form[:blog_domain].value} />
            <input type="hidden" name={@gsc_connect_form[:connect_site_domain].name} value={if Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_site_domain].value), do: "true", else: "false"} />
            <input type="hidden" name={@gsc_connect_form[:connect_blog_domain].name} value={if Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_blog_domain].value), do: "true", else: "false"} />

            <div class="db-gsc-review-list">
              <div :for={property <- review_gsc_properties(@gsc_connect_form)} class="db-gsc-review-item">
                <div>
                  <span class="db-gsc-review-item__label"><%= property.label %></span>
                  <strong><%= property.domain %></strong>
                </div>
                <span class="db-status-pill db-status-pill--neutral"><%= property.property_id %></span>
              </div>
            </div>

            <div class="db-state-card db-state-card--inset">
              <p class="db-state-card__eyebrow">What happens next</p>
              <ul class="db-check-list">
                <li>We store the selected Search Console properties on this site.</li>
                <li>We trigger a sync immediately so the analytics page has real history.</li>
                <li>You can reopen this modal at any time to add or reconnect properties.</li>
              </ul>
            </div>

            <div class="db-state-card__actions">
              <.salad_button variant="ghost" type="button" phx-click="back_gsc_connect_step">Back</.salad_button>
              <.salad_button type="submit" phx-disable-with="Connecting Search Console...">Connect Search Console</.salad_button>
            </div>
          </.form>
        <% else %>
          <.form for={@gsc_connect_form} class="db-card db-card--form db-onboarding-modal__form" phx-change="change_gsc_connect" phx-submit="next_gsc_connect_step">
            <div class="db-gsc-domain-grid">
              <label class={["db-gsc-domain-card", Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_blog_domain].value) && "db-gsc-domain-card--selected"]}>
                <input type="hidden" name={@gsc_connect_form[:connect_blog_domain].name} value="false" />
                <input class="db-gsc-domain-card__checkbox" type="checkbox" name={@gsc_connect_form[:connect_blog_domain].name} value="true" checked={Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_blog_domain].value)} />
                <input type="hidden" name={@gsc_connect_form[:blog_domain].name} value={@gsc_connect_form[:blog_domain].value} />
                <span class="db-gsc-domain-card__kicker">Managed blog domain</span>
                <strong><%= @gsc_connect_form[:blog_domain].value %></strong>
                <p>This is the hosted AutoPublish AI blog property used for published content.</p>
                <span class={"db-status-pill " <> if(gsc_property_connected?(@gsc_properties, @gsc_connect_form[:blog_domain].value), do: "db-status-pill--neutral", else: "db-status-pill--warning")}>
                  <%= if gsc_property_connected?(@gsc_properties, @gsc_connect_form[:blog_domain].value), do: "Already connected", else: "Ready to connect" %>
                </span>
                <.field_errors field={@gsc_connect_form[:connect_blog_domain]} />
              </label>

              <label class={["db-gsc-domain-card", Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_site_domain].value) && "db-gsc-domain-card--selected"]}>
                <input type="hidden" name={@gsc_connect_form[:connect_site_domain].name} value="false" />
                <input class="db-gsc-domain-card__checkbox" type="checkbox" name={@gsc_connect_form[:connect_site_domain].name} value="true" checked={Phoenix.HTML.Form.normalize_value("checkbox", @gsc_connect_form[:connect_site_domain].value)} />
                <input type="hidden" name={@gsc_connect_form[:site_domain].name} value={@gsc_connect_form[:site_domain].value} />
                <span class="db-gsc-domain-card__kicker">Primary site domain</span>
                <strong><%= @gsc_connect_form[:site_domain].value %></strong>
                <p>This is the main site domain that feeds brand demand and search intent into the dashboard.</p>
                <span class={"db-status-pill " <> if(gsc_property_connected?(@gsc_properties, @gsc_connect_form[:site_domain].value), do: "db-status-pill--neutral", else: "db-status-pill--warning")}>
                  <%= if gsc_property_connected?(@gsc_properties, @gsc_connect_form[:site_domain].value), do: "Already connected", else: "Ready to connect" %>
                </span>
                <.field_errors field={@gsc_connect_form[:connect_site_domain]} />
              </label>
            </div>

            <div class="db-state-card db-state-card--inset">
              <p class="db-state-card__eyebrow">Connection notes</p>
              <ul class="db-check-list">
                <li>We use domain properties so subpaths and future pages roll up automatically.</li>
                <li>The managed blog domain helps you separate publish performance from the main site.</li>
                <li>The main site domain makes it easier to compare blog lift against the rest of the brand footprint.</li>
              </ul>
            </div>

            <div class="db-state-card__actions">
              <.salad_button variant="ghost" type="button" phx-click="close_gsc_connect_modal">Cancel</.salad_button>
              <.salad_button type="submit">Review properties</.salad_button>
            </div>
          </.form>
        <% end %>
      </div>
    </div>
    """
  end

  attr :workspace, :map, required: true
  attr :article_form, :any, default: nil
  attr :bulk_keywords_form, :any, required: true
  attr :bulk_keywords_selected, :list, default: []
  attr :bulk_keyword_pool, :list, default: []
  attr :immediate_mode, :boolean, default: false

  defp db_bulk_keywords_modal(assigns) do
    assigns = assign(assigns, :bulk_keywords_mode, bulk_keywords_mode(assigns.bulk_keywords_form))

    ~H"""
    <div class="db-onboarding-modal" role="dialog" aria-modal="true" aria-labelledby="db-bulk-keywords-modal__title">
      <button class="db-onboarding-modal__backdrop" type="button" phx-click="close_bulk_generate_modal" aria-label="Close bulk generate"></button>
      <div class="db-onboarding-modal__panel db-onboarding-modal__panel--wide">
        <div class="db-state-card__copy db-dark-copy">
          <p class="db-state-card__eyebrow">Bulk Generate</p>
          <h2 id="db-bulk-keywords-modal__title" class="db-state-card__title">
            <%= if @immediate_mode, do: "Generate keyword batch", else: "Build a keyword batch" %>
          </h2>
          <p class="db-state-card__body">
            <%= if @immediate_mode,
              do: "Create draft articles now from saved site topics.",
              else: "Queue keyword-led briefs from saved site topics." %>
          </p>
        </div>

        <.form for={@bulk_keywords_form} class="db-card db-card--form db-onboarding-modal__form" phx-change="change_bulk_keywords" phx-submit="queue_bulk_keywords">
          <input type="hidden" name={@bulk_keywords_form[:selection_mode].name} value={@bulk_keywords_form[:selection_mode].value || "chips"} />
          <input type="hidden" name={@bulk_keywords_form[:keywords_csv].name} value={Enum.join(@bulk_keywords_selected, ", ")} />

          <%= if @immediate_mode do %>
            <p class="db-label">Articles</p>
            <input class="db-input" type="number" min="1" name={@bulk_keywords_form[:article_count].name} value={@bulk_keywords_form[:article_count].value || 1} />
          <% else %>
            <input type="hidden" name={@bulk_keywords_form[:cadence].name} value={@bulk_keywords_form[:cadence].value || "now"} />
          <% end %>

          <div class="db-state-card db-state-card--inset">
            <p class="db-state-card__eyebrow">Mode</p>
            <div class="db-tier-chips">
              <button
                type="button"
                class={"db-chip" <> if(@bulk_keywords_mode == "chips", do: " db-chip--active", else: "")}
                phx-click="set_bulk_keywords_mode"
                phx-value-mode="chips"
              >
                Select chips
              </button>
              <button
                type="button"
                class={"db-chip" <> if(@bulk_keywords_mode == "ai", do: " db-chip--active", else: "")}
                phx-click="set_bulk_keywords_mode"
                phx-value-mode="ai"
              >
                Let AI pick
              </button>
            </div>
          </div>

          <%= if @bulk_keywords_mode == "ai" do %>
            <div class="db-state-card db-state-card--inset">
              <p class="db-state-card__eyebrow">AI mode</p>
              <p class="db-state-card__body">AI will use the site keyword pool.</p>
            </div>
          <% else %>
            <div class="db-state-card db-state-card--inset">
              <p class="db-state-card__eyebrow">Saved keywords</p>
              <p class="db-state-card__body"><%= length(@bulk_keywords_selected) %> selected</p>

              <div class="db-tier-chips">
                <button
                  :for={keyword <- @bulk_keyword_pool}
                  type="button"
                  class={"db-chip" <> if(keyword in @bulk_keywords_selected, do: " db-chip--active", else: "")}
                  phx-click="toggle_bulk_keyword"
                  phx-value-keyword={keyword}
                >
                  <%= keyword %>
                </button>
              </div>

              <.field_errors field={@bulk_keywords_form[:keywords_csv]} />
            </div>
          <% end %>

          <%= if @immediate_mode do %>
            <.db_bulk_generation_options form={@bulk_keywords_form} workspace={@workspace} />
          <% else %>
            <.db_bulk_article_options article_form={@article_form} workspace={@workspace} />
          <% end %>

          <div class="db-state-card__actions">
            <.salad_button variant="ghost" type="button" phx-click="close_bulk_generate_modal">Cancel</.salad_button>
            <.salad_button type="submit" phx-disable-with={if(@immediate_mode, do: "Generating...", else: "Queuing batch...") }>
              <%= if @immediate_mode, do: "Generate batch", else: "Queue batch" %>
            </.salad_button>
          </div>
        </.form>
      </div>
    </div>
    """
  end

  attr :workspace, :map, required: true
  attr :article_form, :any, default: nil
  attr :bulk_youtube_form, :any, required: true
  attr :immediate_mode, :boolean, default: false

  defp db_bulk_youtube_modal(assigns) do
    ~H"""
    <div class="db-onboarding-modal" role="dialog" aria-modal="true" aria-labelledby="db-bulk-youtube-modal__title">
      <button class="db-onboarding-modal__backdrop" type="button" phx-click="close_bulk_generate_modal" aria-label="Close bulk generate"></button>
      <div class="db-onboarding-modal__panel db-onboarding-modal__panel--wide">
        <div class="db-state-card__copy db-dark-copy">
          <p class="db-state-card__eyebrow">Bulk Generate</p>
          <h2 id="db-bulk-youtube-modal__title" class="db-state-card__title">
            <%= if @immediate_mode, do: "Generate from YouTube", else: "Build from YouTube" %>
          </h2>
          <p class="db-state-card__body">
            <%= if @immediate_mode,
              do: "Turn a video or playlist into a draft now.",
              else: "Turn a video or playlist into a queued batch." %>
          </p>
        </div>

        <.form for={@bulk_youtube_form} class="db-card db-card--form db-onboarding-modal__form" phx-change="change_bulk_youtube" phx-submit="queue_bulk_youtube">
          <p class="db-label">YouTube URL</p>
          <input class="db-input" type="text" name={@bulk_youtube_form[:urls].name} value={@bulk_youtube_form[:urls].value} placeholder="Paste a video or playlist URL" />
          <p class="db-field-hint">Supports a video or playlist URL.</p>
          <.field_errors field={@bulk_youtube_form[:urls]} />

          <%= if @immediate_mode do %>
            <.db_bulk_generation_options form={@bulk_youtube_form} workspace={@workspace} />
          <% else %>
            <.db_bulk_article_options article_form={@article_form} workspace={@workspace} />
          <% end %>

          <div class="db-state-card__actions">
            <.salad_button variant="ghost" type="button" phx-click="close_bulk_generate_modal">Cancel</.salad_button>
            <.salad_button type="submit" phx-disable-with={if(@immediate_mode, do: "Generating...", else: "Queuing batch...") }>
              <%= if @immediate_mode, do: "Generate batch", else: "Queue batch" %>
            </.salad_button>
          </div>
        </.form>
      </div>
    </div>
    """
  end

  attr :article_form, :any, required: true
  attr :workspace, :map, required: true

  defp db_bulk_article_options(assigns) do
    ~H"""
    <div class="db-state-card db-state-card--inset">
      <p class="db-state-card__eyebrow">Article settings</p>

      <p class="db-label">Length</p>
      <select class="db-input" name={@article_form[:target_word_count].name}>
        <option value="2000" selected={@article_form[:target_word_count].value == 2000}>Long · 2,000 words · 1.0 credits</option>
        <option value="700" selected={@article_form[:target_word_count].value == 700}>Short · 700 words · 0.5 credits</option>
      </select>

      <p class="db-label">SEO country</p>
      <div class="db-tier-chips">
        <%= for country <- ArticleLocalization.countries() do %>
          <label class={"db-chip" <> if(@article_form[:country].value == country.code, do: " db-chip--active", else: "") }>
            <input class="db-choice-input" type="radio" name={@article_form[:country].name} value={country.code} checked={@article_form[:country].value == country.code} />
            <span class={[ArticleLocalization.flag_class(country.code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
            <span><%= country.label %></span>
          </label>
        <% end %>
      </div>

      <p class="db-label">Generation locale</p>
      <div class="db-tier-chips">
        <%= for locale <- ArticleLocalization.locales() do %>
          <label class={"db-chip" <> if(@article_form[:locale].value == locale.code, do: " db-chip--active", else: "") }>
            <input class="db-choice-input" type="radio" name={@article_form[:locale].name} value={locale.code} checked={@article_form[:locale].value == locale.code} />
            <span class={[ArticleLocalization.flag_class(locale.country_code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
            <span><%= locale.label %></span>
          </label>
        <% end %>
      </div>

      <p class="db-label">Model</p>
      <select class="db-input" name={@article_form[:generation_model].name}>
        <%= for model <- ArticleGeneration.available_models_for_plan(@workspace.plan_key) do %>
          <option value={model} selected={@article_form[:generation_model].value == model}><%= model %></option>
        <% end %>
      </select>

      <p class="db-label">Visual source</p>
      <select class="db-input" name={@article_form[:visual_source].name}>
        <option value="ai" selected={@article_form[:visual_source].value == "ai"}>AI images</option>
        <option value="stock" selected={@article_form[:visual_source].value == "stock"}>Stock images</option>
      </select>

      <p class="db-label">Visual count</p>
      <select class="db-input" name={@article_form[:images_per_article].name}>
        <option value="1" selected={to_string(@article_form[:images_per_article].value) == "1"}>1 (cover only)</option>
        <option value="3" selected={to_string(@article_form[:images_per_article].value) == "3"}>3 (cover + 2 in article)</option>
        <option value="5" selected={to_string(@article_form[:images_per_article].value) == "5"}>5 (cover + 4)</option>
      </select>
    </div>
    """
  end

  attr :form, :any, required: true
  attr :workspace, :map, required: true

  defp db_bulk_generation_options(assigns) do
    ~H"""
    <div class="db-state-card db-state-card--inset">
      <p class="db-state-card__eyebrow">Generation settings</p>

      <p class="db-label">Length</p>
      <select class="db-input" name={@form[:target_word_count].name}>
        <option value="2000" selected={@form[:target_word_count].value == 2000}>Long · 2,000 words · 1.0 credits</option>
        <option value="700" selected={@form[:target_word_count].value == 700}>Short · 700 words · 0.5 credits</option>
      </select>

      <p class="db-label">SEO country</p>
      <div class="db-tier-chips">
        <%= for country <- ArticleLocalization.countries() do %>
          <label class={"db-chip" <> if(@form[:country].value == country.code, do: " db-chip--active", else: "") }>
            <input class="db-choice-input" type="radio" name={@form[:country].name} value={country.code} checked={@form[:country].value == country.code} />
            <span class={[ArticleLocalization.flag_class(country.code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
            <span><%= country.label %></span>
          </label>
        <% end %>
      </div>

      <p class="db-label">Generation locale</p>
      <div class="db-tier-chips">
        <%= for locale <- ArticleLocalization.locales() do %>
          <label class={"db-chip" <> if(@form[:locale].value == locale.code, do: " db-chip--active", else: "") }>
            <input class="db-choice-input" type="radio" name={@form[:locale].name} value={locale.code} checked={@form[:locale].value == locale.code} />
            <span class={[ArticleLocalization.flag_class(locale.country_code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
            <span><%= locale.label %></span>
          </label>
        <% end %>
      </div>

      <p class="db-label">Model</p>
      <select class="db-input" name={@form[:generation_model].name}>
        <%= for model <- ArticleGeneration.available_models_for_plan(@workspace.plan_key) do %>
          <option value={model} selected={@form[:generation_model].value == model}><%= model %></option>
        <% end %>
      </select>

      <p class="db-label">Visual source</p>
      <select class="db-input" name={@form[:visual_source].name}>
        <option value="ai" selected={@form[:visual_source].value == "ai"}>AI images</option>
        <option value="stock" selected={@form[:visual_source].value == "stock"}>Stock images</option>
      </select>

      <p class="db-label">Visual count</p>
      <select class="db-input" name={@form[:images_per_article].name}>
        <option value="1" selected={to_string(@form[:images_per_article].value) == "1"}>1 (cover only)</option>
        <option value="3" selected={to_string(@form[:images_per_article].value) == "3"}>3 (cover + 2 in article)</option>
        <option value="5" selected={to_string(@form[:images_per_article].value) == "5"}>5 (cover + 4)</option>
      </select>
    </div>
    """
  end

  # ─── Upgrade Banner ───────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil

  defp db_upgrade_banner(assigns) do
    ~H"""
    <div class="db-upgrade-banner">
      <span class="db-upgrade-banner__text">
        Subscribe
      </span>
      <div class="db-upgrade-banner__actions">
        <.salad_button class="db-upgrade-banner__btn" variant="ghost" navigate={dashboard_path(@site_id, :billing)}>Subscription →</.salad_button>
      </div>
    </div>
    """
  end

  # ─── Overview ────────────────────────────────────────────────────────────────

  defp page_overview(assigns), do: OverviewPage.page_overview(assigns)

  # ─── Custom Domains ──────────────────────────────────────────────────────────

  # ─── Sites ────────────────────────────────────────────────────────────────────

  attr :sites, :list, required: true

  defp page_sites(assigns), do: SitesPage.page_sites(assigns)

  defp page_new_site(assigns), do: NewSitePage.page_new_site(assigns)

  defp page_site_domains(assigns), do: SiteDomainsPage.page_site_domains(assigns)

  attr :route_params, :map, required: true
  attr :site_id, :string, default: nil
  attr :site, :any, required: true
  attr :site_settings_tab, :string, required: true
  attr :site_settings_form, :any, required: true
  attr :theme_config, :map, required: true
  attr :theme_config_form, :any, required: true
  attr :theme_slug, :string, default: "organic"
  attr :custom_domains, :list, default: []

  defp page_site_detail(assigns) do
    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title type-display">Site Settings</h1>
        <div class="db-page-header__actions">
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_detail)} />
        </div>
      </div>

      <div class="db-tab-bar phoenix-shared__mb-24">
        <%= for {label, tab} <- [{"Brand", "brand"}, {"Theme", "theme"}, {"Content Options", "content-options"}, {"Domains", "domains"}] do %>
          <button
            class={"db-tab#{if @site_settings_tab == tab, do: " db-tab--active", else: ""}"}
            type="button"
            phx-click="set_site_settings_tab"
            phx-value-tab={tab}
          >
            <%= label %>
          </button>
        <% end %>
      </div>

      <%= case @site_settings_tab do %>
        <% "brand" -> %>
          <.form for={@site_settings_form} class="db-card db-card--form phoenix-shared__max-720" phx-change="change_site_settings" phx-submit="save_site_settings">
            <p class="db-label">Site Name</p>
            <input class="db-input" type="text" name={@site_settings_form[:name].name} value={@site_settings_form[:name].value} placeholder="My Site" />
            <.field_errors field={@site_settings_form[:name]} />

            <p class="db-label">Managed blog subdomain</p>
            <input class="db-input" type="text" name={@site_settings_form[:slug].name} value={@site_settings_form[:slug].value} placeholder="northstar-editorial" />
            <.field_errors field={@site_settings_form[:slug]} />
            <p class="db-field-hint">Hosted publishing URL: <strong><%= if @site, do: managed_blog_domain(@site), else: "your-site.autopublishai.com" %></strong></p>

            <p class="db-label">Website URL</p>
            <input class="db-input" type="url" name={@site_settings_form[:primary_domain].name} value={@site_settings_form[:primary_domain].value} placeholder="https://yourdomain.com" />
            <.field_errors field={@site_settings_form[:primary_domain]} />

            <p class="db-label">Landing Page URL</p>
            <input class="db-input" type="url" name={@site_settings_form[:landing_page_url].name} value={@site_settings_form[:landing_page_url].value} placeholder="https://yourdomain.com" />
            <.field_errors field={@site_settings_form[:landing_page_url]} />

            <%= if brand_regeneration_required?(@site, @site_settings_form[:landing_page_url].value) do %>
              <div class="db-state-card dashboard-page-live__state-card--inset">
                <p class="db-state-card__eyebrow">Brand regeneration</p>
                <p class="db-state-card__body">The website URL is valid and differs from the current brand source. Regenerate the brand profile to refresh the stored summary and embeddings.</p>
                <div class="db-state-card__actions">
                  <.salad_button variant="ghost" type="button" phx-click="regenerate_site_brand" phx-value-website_url={@site_settings_form[:landing_page_url].value} phx-disable-with="Regenerating brand profile...">Regenerate brand profile</.salad_button>
                </div>
              </div>
            <% end %>

            <p class="db-label">Brand Name</p>
            <input class="db-input" type="text" name={@site_settings_form[:brand_name].name} value={@site_settings_form[:brand_name].value} placeholder="My Brand" />
            <.field_errors field={@site_settings_form[:brand_name]} />

            <p class="db-label">Brand Overview</p>
            <textarea class="db-input db-textarea" rows="4" name={@site_settings_form[:brand_overview].name} placeholder="Summarize the brand, offer, and positioning…"><%= @site_settings_form[:brand_overview].value %></textarea>
            <.field_errors field={@site_settings_form[:brand_overview]} />

            <p class="db-label">Key Features / Products</p>
            <textarea class="db-input db-textarea" rows="4" name={@site_settings_form[:key_features].name} placeholder="List the products, features, or services the content should emphasize…"><%= @site_settings_form[:key_features].value %></textarea>
            <.field_errors field={@site_settings_form[:key_features]} />

            <p class="db-label">Brand Voice</p>
            <textarea class="db-input db-textarea" rows="4" name={@site_settings_form[:brand_voice].name} placeholder="Describe the tone and voice for content on this site…"><%= @site_settings_form[:brand_voice].value %></textarea>
            <.field_errors field={@site_settings_form[:brand_voice]} />
            <.salad_button type="submit" phx-disable-with="Saving changes...">Save Changes</.salad_button>
          </.form>

        <% "theme" -> %>
          <div class="db-theme-grid dashboard-page-live__theme-grid">
            <button
              class={[
                "db-theme-card",
                @theme_slug == "organic" && "db-theme-card--active",
                "dashboard-page-live__theme-card"
              ]}
              type="button"
              aria-pressed={@theme_slug == "organic"}
              phx-click="select_theme"
              phx-value-theme_slug="organic"
            >
              <div class="db-theme-card__preview dashboard-page-live__theme-card__preview dashboard-page-live__theme-card__preview--organic">
                <.ui_icon name="sparkles" class="db-theme-card__preview-icon db-theme-card__preview-icon--organic" />
              </div>
              <p class="db-theme-card__name">Organic</p>
              <p class="db-theme-card__desc">Warm cream editorial — shared typography set</p>
            </button>
            <button
              class={[
                "db-theme-card",
                @theme_slug == "highway" && "db-theme-card--active",
                "dashboard-page-live__theme-card"
              ]}
              type="button"
              aria-pressed={@theme_slug == "highway"}
              phx-click="select_theme"
              phx-value-theme_slug="highway"
            >
              <div class="db-theme-card__preview dashboard-page-live__theme-card__preview dashboard-page-live__theme-card__preview--highway">
                <.ui_icon name="hexagon" class="db-theme-card__preview-icon db-theme-card__preview-icon--highway" />
              </div>
              <p class="db-theme-card__name">Highway</p>
              <p class="db-theme-card__desc">Dark tech editorial — 3-column layout</p>
            </button>
            <button
              class={[
                "db-theme-card",
                @theme_slug == "brute" && "db-theme-card--active",
                "dashboard-page-live__theme-card"
              ]}
              type="button"
              aria-pressed={@theme_slug == "brute"}
              phx-click="select_theme"
              phx-value-theme_slug="brute"
            >
              <div class="db-theme-card__preview dashboard-page-live__theme-card__preview dashboard-page-live__theme-card__preview--brute">
                <.ui_icon name="file-text" class="db-theme-card__preview-icon db-theme-card__preview-icon--brute" />
              </div>
              <p class="db-theme-card__name">Brute</p>
              <p class="db-theme-card__desc">Bright brutalist magazine — bold cards and visible authors</p>
            </button>
            <button
              class={[
                "db-theme-card",
                @theme_slug == "transact" && "db-theme-card--active",
                "dashboard-page-live__theme-card"
              ]}
              type="button"
              aria-pressed={@theme_slug == "transact"}
              phx-click="select_theme"
              phx-value-theme_slug="transact"
            >
              <div class="db-theme-card__preview dashboard-page-live__theme-card__preview dashboard-page-live__theme-card__preview--transact">
                <.ui_icon name="briefcase-business" class="db-theme-card__preview-icon db-theme-card__preview-icon--transact" />
              </div>
              <p class="db-theme-card__name">Transact</p>
              <p class="db-theme-card__desc">Dark magazine — featured posts, tags, and structured reading</p>
            </button>
          </div>

          <.form for={@theme_config_form} phx-change="change_theme_config" phx-submit="save_theme_config" class="phoenix-shared__max-640">
            <input type="hidden" name={@theme_config_form[:theme_slug].name} value={@theme_slug} />
            <div class="db-card db-card--form dashboard-page-live__card--mb-16">
              <h3 class="db-card__title type-display phoenix-shared__mb-16">Site Identity</h3>
              <p class="db-label">Site title</p>
              <input class="db-input" type="text" name={@theme_config_form[:site_title].name} value={@theme_config_form[:site_title].value} placeholder="My Blog" />
              <.field_errors field={@theme_config_form[:site_title]} />
              <p class="db-label">Site tagline</p>
              <input class="db-input" type="text" name={@theme_config_form[:site_tagline].name} value={@theme_config_form[:site_tagline].value} placeholder="An editorial blog about living beautifully." />
              <.field_errors field={@theme_config_form[:site_tagline]} />
            </div>

            <div class="db-card db-card--form dashboard-page-live__card--mb-16">
              <h3 class="db-card__title type-display phoenix-shared__mb-16">Hero Section</h3>
              <p class="db-label">Hero headline</p>
              <input class="db-input" type="text" name={@theme_config_form[:hero_title].name} value={@theme_config_form[:hero_title].value} placeholder="Stories worth reading, delivered weekly" />
              <.field_errors field={@theme_config_form[:hero_title]} />
              <p class="db-label">Hero subtitle</p>
              <input class="db-input" type="text" name={@theme_config_form[:hero_subtitle].name} value={@theme_config_form[:hero_subtitle].value} placeholder="Curated lifestyle, travel, and culture directly to your inbox." />
              <.field_errors field={@theme_config_form[:hero_subtitle]} />
              <p class="db-label">Subscribe button label</p>
              <input class="db-input" type="text" name={@theme_config_form[:subscribe_cta].name} value={@theme_config_form[:subscribe_cta].value} placeholder="Join Newsletter" />
              <.field_errors field={@theme_config_form[:subscribe_cta]} />
            </div>

            <div class="db-card db-card--form dashboard-page-live__card--mb-16">
              <h3 class="db-card__title type-display phoenix-shared__mb-16">Navigation Links</h3>
              <p class="db-field-hint phoenix-shared__mb-8">Comma-separated labels, e.g. Lifestyle, Food, Travel, Health</p>
              <input class="db-input" type="text" name={@theme_config_form[:nav_links_csv].name} value={@theme_config_form[:nav_links_csv].value} placeholder="Lifestyle, Food, Travel, Health" />
              <.field_errors field={@theme_config_form[:nav_links_csv]} />
            </div>

            <div class="db-card db-card--form dashboard-page-live__card--mb-16">
              <h3 class="db-card__title type-display phoenix-shared__mb-16">Footer</h3>
              <p class="db-label">Footer tagline</p>
              <input class="db-input" type="text" name={@theme_config_form[:footer_tagline].name} value={@theme_config_form[:footer_tagline].value} placeholder="An editorial blog about living beautifully." />
              <.field_errors field={@theme_config_form[:footer_tagline]} />
            </div>

            <div class="db-card db-card--form dashboard-page-live__card--mb-20">
              <h3 class="db-card__title type-display phoenix-shared__mb-16">Social Links</h3>
              <p class="db-label">Instagram URL</p>
              <input class="db-input" type="url" name={@theme_config_form[:instagram_href].name} value={@theme_config_form[:instagram_href].value} placeholder="https://instagram.com/your-handle" />
              <.field_errors field={@theme_config_form[:instagram_href]} />
              <p class="db-label">Pinterest URL</p>
              <input class="db-input" type="url" name={@theme_config_form[:pinterest_href].name} value={@theme_config_form[:pinterest_href].value} placeholder="https://pinterest.com/your-handle" />
              <.field_errors field={@theme_config_form[:pinterest_href]} />
            </div>

            <div class="phoenix-shared__actions-row">
              <.salad_button type="submit" phx-disable-with="Saving theme...">Save Theme</.salad_button>
              <.salad_button
                variant="ghost"
                href={
                  if Map.get(@route_params, "site_id") do
                    case @theme_slug do
                      "highway" -> "/preview/highway/#{Map.get(@route_params, "site_id")}"
                      "brute" -> "/preview/brute/#{Map.get(@route_params, "site_id")}"
                      "transact" -> "/preview/transact/#{Map.get(@route_params, "site_id")}"
                      _ -> "/preview/#{Map.get(@route_params, "site_id")}"
                    end
                  else
                    "#"
                  end
                }
                target="_blank"
              >↗ Preview Live Theme</.salad_button>
            </div>
          </.form>

        <% "content-options" -> %>
          <.form for={@site_settings_form} class="db-card db-card--form phoenix-shared__max-640" phx-change="change_site_settings" phx-submit="save_site_settings">
            <p class="db-label">Default Language</p>
            <select class="db-input" name={@site_settings_form[:default_language].name}>
              <option value="en" selected={@site_settings_form[:default_language].value == "en"}>English</option>
              <option value="fr" selected={@site_settings_form[:default_language].value == "fr"}>French</option>
              <option value="de" selected={@site_settings_form[:default_language].value == "de"}>German</option>
              <option value="es" selected={@site_settings_form[:default_language].value == "es"}>Spanish</option>
            </select>
            <.field_errors field={@site_settings_form[:default_language]} />
            <p class="db-label">CMS Type</p>
            <select class="db-input" name={@site_settings_form[:cms_type].name}>
              <option value="managed" selected={@site_settings_form[:cms_type].value == "managed"}>Managed blog (AutoPublish AI)</option>
              <option value="wordpress" selected={@site_settings_form[:cms_type].value == "wordpress"}>WordPress</option>
              <option value="ghost" selected={@site_settings_form[:cms_type].value == "ghost"}>Ghost</option>
              <option value="shopify" selected={@site_settings_form[:cms_type].value == "shopify"}>Shopify</option>
            </select>
            <.field_errors field={@site_settings_form[:cms_type]} />
            <.salad_button type="submit" phx-disable-with="Saving changes...">Save Changes</.salad_button>
          </.form>

        <% "domains" -> %>
          <div class="db-card">
            <div class="db-card__header">
              <h2 class="db-card__title">Domains for this site</h2>
              <span class="db-badge db-badge--neutral"><%= Enum.count(@custom_domains) + 1 %> total</span>
            </div>

            <.salad_table class="salad-table-shell--domains">
              <:header>
                <th>Domain</th>
                <th>Type</th>
                <th>Status</th>
                <th>Actions</th>
              </:header>

              <:row>
                <tr>
                  <td><strong><%= if @site, do: managed_blog_domain(@site), else: "—" %></strong></td>
                  <td><span class="db-badge db-badge--neutral">Managed subdomain</span></td>
                  <td><span class="db-badge db-badge--success">Active</span></td>
                  <td class="salad-table__muted">—</td>
                </tr>
              </:row>

              <:row :for={domain <- @custom_domains}>
                <tr data-domain-id={domain.id}>
                  <td><strong><%= domain.domain %></strong></td>
                  <td><span class="db-badge db-badge--neutral">Custom</span></td>
                  <td>
                    <span class={"db-badge #{domain_status_badge_class(domain.status)}"}>
                      <%= String.capitalize(domain.status) %>
                    </span>
                  </td>
                  <td>
                    <div class="salad-table__actions" data-domain-id={domain.id}>
                      <.salad_button
                        size="sm"
                        variant="secondary"
                        type="button"
                        phx-click="verify_domain"
                        phx-disable-with="Verifying DNS..."
                        phx-value-domain_id={domain.id}
                      >
                        Verify DNS
                      </.salad_button>
                      <.salad_button
                        size="sm"
                        variant="danger"
                        type="button"
                        phx-click="remove_domain"
                        phx-disable-with="Removing domain..."
                        phx-value-domain_id={domain.id}
                        data-confirm="Remove this domain?"
                      >
                        Remove
                      </.salad_button>
                    </div>
                  </td>
                </tr>
              </:row>
            </.salad_table>

            <.db_table_pagination />

            <%= if Enum.empty?(@custom_domains) do %>
              <div class="db-table-empty phoenix-shared__mt-16">
                <div class="db-table-empty__head">
                  <span class="db-table-empty__title">No custom domain connected yet</span>
                  <span class="db-status-pill db-status-pill--neutral">Managed subdomain only</span>
                </div>
                <p class="db-table-empty__body">This site is currently served from its managed subdomain. Add a custom domain when you are ready to map a branded hostname to the site.</p>
              </div>
            <% end %>
          </div>

      <% end %>
    </div>
    """
  end

  attr :keyword, :string, required: true
  attr :volume, :integer, required: true
  attr :priority_score, :integer, required: true
  attr :kd, :integer, required: true

  defp db_keyword_row(assigns) do
    ~H"""
    <tr>
      <td><%= @keyword %></td>
      <td class="salad-table__muted"><%= metric_display(@volume) %></td>
      <td class="salad-table__muted"><%= cpc_display(@priority_score) %></td>
      <td><span class={"db-kd-badge db-kd-badge--#{kd_color(@kd)}"}><%= metric_display(@kd) %>%</span></td>
    </tr>
    """
  end

  attr :keyword, :string, required: true
  attr :volume, :integer, required: true
  attr :priority_score, :integer, required: true
  attr :kd, :integer, required: true
  attr :article_selected_keywords, :list, default: []
  attr :primary_keyword, :string, default: nil

  defp db_keyword_picker_row(assigns) do
    selected? = Enum.member?(assigns.article_selected_keywords || [], assigns.keyword)
    primary? = normalize_article_form_text(assigns.primary_keyword) == assigns.keyword
    assigns = assign(assigns, :selected?, selected?)
    assigns = assign(assigns, :primary?, primary?)

    ~H"""
    <div class={[
      "db-keyword-picker-row",
      @selected? && "db-keyword-picker-row--selected",
      @primary? && "db-keyword-picker-row--primary"
    ]}>
      <div class="db-keyword-picker-row__content">
        <div class="db-keyword-picker-row__title-row">
          <strong class="db-keyword-picker-row__title"><%= @keyword %></strong>

          <div class="db-keyword-picker-row__badges">
            <%= if @selected? do %>
              <span class="db-status-pill db-status-pill--neutral">Selected</span>
            <% end %>

            <%= if @primary? do %>
              <span class="db-status-pill db-status-pill--success">Primary</span>
            <% end %>
          </div>
        </div>

        <div class="db-keyword-picker-row__signals">
          <span class="db-keyword-signal">
            <span class="db-keyword-signal__label">Volume</span>
            <span class="db-keyword-signal__value"><%= metric_display(@volume) %></span>
          </span>

          <span class="db-keyword-signal">
            <span class="db-keyword-signal__label">Priority</span>
            <span class="db-keyword-signal__value"><%= cpc_display(@priority_score) %></span>
          </span>

          <span class="db-keyword-signal">
            <span class="db-keyword-signal__label">KD</span>
            <span class={"db-kd-badge db-kd-badge--#{kd_color(@kd)}"}><%= metric_display(@kd) %>%</span>
          </span>
        </div>
      </div>

      <div class="db-keyword-picker-row__actions">
        <.salad_button
          size="sm"
          variant={if @selected?, do: "secondary", else: "ghost"}
          type="button"
          phx-click="toggle_article_keyword"
          phx-value-keyword={@keyword}
        >
          <%= if @selected?, do: "Selected", else: "Add keyword" %>
        </.salad_button>
        <.salad_button
          size="sm"
          variant={if @primary?, do: "secondary", else: "ghost"}
          type="button"
          phx-click="set_article_primary_keyword"
          phx-value-keyword={@keyword}
        >
          <%= if @primary?, do: "Primary", else: "Make primary" %>
        </.salad_button>
      </div>
    </div>
    """
  end

  attr :keyword, :string, required: true
  attr :primary_keyword, :string, default: nil

  defp db_selected_keyword_item(assigns) do
    primary? = normalize_article_form_text(assigns.primary_keyword) == assigns.keyword
    assigns = assign(assigns, :primary?, primary?)

    ~H"""
    <div class={[
      "db-selected-keyword-item",
      @primary? && "db-selected-keyword-item--primary"
    ]}>
      <div class="db-selected-keyword-item__copy">
        <div class="db-selected-keyword-item__title-row">
          <strong class="db-selected-keyword-item__title"><%= @keyword %></strong>

          <span class={[
            "db-status-pill",
            if(@primary?, do: "db-status-pill--success", else: "db-status-pill--neutral")
          ]}>
            <%= if @primary?, do: "Primary keyword", else: "Supporting keyword" %>
          </span>
        </div>

        <p class="db-selected-keyword-item__body">
          <%= if @primary?, do: "This keyword drives the initial title and search intent for the draft.", else: "This keyword stays attached to the brief so the draft keeps the surrounding topic coverage." %>
        </p>
      </div>

      <div class="db-selected-keyword-item__actions">
        <%= if not @primary? do %>
          <.salad_button
            size="sm"
            variant="ghost"
            type="button"
            phx-click="set_article_primary_keyword"
            phx-value-keyword={@keyword}
          >
            Make primary
          </.salad_button>
        <% end %>

        <.salad_button
          size="sm"
          variant="ghost"
          type="button"
          phx-click="toggle_article_keyword"
          phx-value-keyword={@keyword}
        >
          Remove
        </.salad_button>
      </div>
    </div>
    """
  end

  @spec metric_display(integer()) :: String.t()
  defp metric_display(value) when is_integer(value) and value > 0, do: Integer.to_string(value)
  defp metric_display(_value), do: "—"

  @spec cpc_display(integer()) :: String.t()
  defp cpc_display(value) when is_integer(value) and value > 0,
    do: "$#{Float.round(value / 100, 2)}"

  defp cpc_display(_value), do: "—"

  @spec selected_keyword_count_label(non_neg_integer()) :: String.t()
  defp selected_keyword_count_label(1), do: "1 keyword selected"
  defp selected_keyword_count_label(count), do: "#{count} keywords selected"

  @spec article_primary_keyword_selected?(String.t() | nil, [String.t()] | nil) :: boolean()
  defp article_primary_keyword_selected?(primary_keyword, selected_keywords) do
    normalized_primary = normalize_article_form_text(primary_keyword)

    normalized_primary != "" and
      normalized_primary in normalize_article_keywords(selected_keywords)
  end

  @spec kd_color(integer()) :: String.t()
  defp kd_color(kd) when kd >= 70, do: "hard"
  defp kd_color(kd) when kd >= 45, do: "medium"
  defp kd_color(_kd), do: "easy"

  # ─── Keyword Research ─────────────────────────────────────────────────────────

  attr :site, :map, default: nil
  attr :site_id, :string, default: nil
  attr :keyword_results, :list, default: nil
  attr :keyword_research_form, :any, required: true
  attr :keyword_page_number, :integer, default: 1
  attr :keyword_results_loading, :boolean, default: false

  defp page_keyword_research(assigns) do
    ~H"""
    <div class="db-page db-page--keyword-research">
      <%= if @site_id do %>
        <.db_page_header title={if @site, do: "Keyword Research for #{@site.name}", else: "Keyword Research"}>
          <:actions>
            <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_keyword_research)} />
            <.salad_button navigate={dashboard_path(@site_id, :new_article)}>Start article</.salad_button>
            <span class="db-status-pill db-status-pill--neutral">Live search suggestions</span>
          </:actions>
        </.db_page_header>
      <% end %>

      <%= if @site_id do %>
        <.form
          for={@keyword_research_form}
          class="db-kw-workbench"
          phx-change="change_keyword_research"
          phx-submit="run_keyword_research"
        >
          <div class="db-kw-workbench__main">
            <div class="db-kw-workbench__copy">
              <p class="db-state-card__eyebrow">Brand-led discovery</p>
              <h2 class="db-kw-workbench__title">Generate keyword pages from your site</h2>
              <p class="db-kw-workbench__body">
                Use your site and live search suggestions to build each page.
              </p>
            </div>

            <div class="db-kw-meta-grid">
              <div class="db-kw-meta-card">
                <span class="db-kw-meta-card__label">Site domain</span>
                <strong><%= if @site, do: @site.primary_domain, else: "Selected site" %></strong>
                <p><%= Map.get(@site || %{}, :name, "Selected site") %></p>
              </div>

              <div class="db-kw-meta-card">
                <span class="db-kw-meta-card__label">Source page</span>
                <strong><%= Map.get(@site || %{}, :brand_source_url) || Map.get(@site || %{}, :landing_page_url) || "Waiting for site page" %></strong>
                <p>We use the latest site page.</p>
              </div>

              <div class="db-kw-meta-card">
                <span class="db-kw-meta-card__label">Saved page</span>
                <strong>Page <%= @keyword_page_number %></strong>
                <p><%= if @keyword_results && @keyword_results != [], do: "#{length(@keyword_results)} keywords saved in this page.", else: "Generate the first saved page to populate the library." %></p>
              </div>
            </div>
          </div>

          <div class="db-kw-workbench__action">
            <label class="db-label" for="keyword-research-locale">Locale</label>
            <select id="keyword-research-locale" class="db-input db-search-bar__country" name={@keyword_research_form[:locale].name}>
              <option value="en-US" selected={@keyword_research_form[:locale].value == "en-US"}>US</option>
              <option value="en-GB" selected={@keyword_research_form[:locale].value == "en-GB"}>UK</option>
              <option value="en-CA" selected={@keyword_research_form[:locale].value == "en-CA"}>CA</option>
              <option value="en-AU" selected={@keyword_research_form[:locale].value == "en-AU"}>AU</option>
            </select>
            <.field_errors field={@keyword_research_form[:locale]} />

            <div class="db-kw-action-card">
              <p class="db-state-card__eyebrow">Generate next page</p>
              <h3 class="db-state-card__title">Create a keyword page</h3>
              <p class="db-state-card__body">
                Generate keyword ideas for the selected locale.
              </p>
              <.salad_button class="db-kw-action-card__button" type="submit" phx-disable-with="Generating keyword page...">
                Create page 1
              </.salad_button>
            </div>
          </div>
        </.form>
      <% else %>
        <.db_no_site_selected />
      <% end %>

      <div class="db-zero-grid db-zero-grid--keyword">
        <.db_state_card
          eyebrow="Related keywords"
          icon="search"
          title="Brand-led keyword opportunities"
          body="Each page mixes your site with live search suggestions."
        >
          <%= if @keyword_results_loading do %>
            <div class="db-table-empty">
              <div class="db-table-empty__head">
                <span class="db-table-empty__title">Generating keyword page <%= @keyword_page_number %></span>
                <span class="db-status-pill db-status-pill--neutral">Working</span>
              </div>
              <p class="db-table-empty__body">Building your next keyword page...</p>
              <.db_skeleton_lines count={5} />
            </div>
          <% else %>
            <%= if @keyword_results && @keyword_results != [] do %>
              <.salad_table class="salad-table-shell--kw">
                <:header>
                  <th>Keywords</th>
                  <th>Volume</th>
                  <th>CPC</th>
                  <th>KD%</th>
                </:header>

                <:row :for={row <- @keyword_results}>
                  <.db_keyword_row keyword={row.keyword} volume={row.volume} priority_score={row.priority_score} kd={row.difficulty} />
                </:row>
              </.salad_table>

              <.db_table_pagination
                click_event="load_keyword_research_page"
                current_page={@keyword_page_number}
                previous_page={if @keyword_page_number > 1, do: @keyword_page_number - 1}
                next_page={@keyword_page_number + 1}
                previous_loading_text="Generating previous page..."
                next_loading_text="Generating next page..."
                page_loading_text="Generating page..."
              />
            <% else %>
              <div class="db-table-empty">
                <div class="db-table-empty__head">
                  <span class="db-table-empty__title">No keyword rows yet</span>
                  <span class="db-status-pill db-status-pill--neutral">Awaiting brand analysis</span>
                </div>
                <p class="db-table-empty__body">Generate the first page to see keywords.</p>
              </div>
            <% end %>
          <% end %>
        </.db_state_card>

        <.db_state_card
          eyebrow="Saved library"
          icon="plus"
          title="Saved keyword pool"
          body="Saved keywords can help future articles."
        >
          <div class="db-empty-stack">
            <span class="db-status-pill db-status-pill--neutral"><%= if @keyword_results == [] or is_nil(@keyword_results), do: "No keywords", else: "Page #{@keyword_page_number} saved" %></span>
            <%= if @keyword_results && @keyword_results != [] do %>
              <ul class="db-check-list">
                <%= for row <- Enum.take(@keyword_results, 6) do %>
                  <li><%= row.keyword %></li>
                <% end %>
              </ul>
            <% else %>
              <p class="db-table-empty__body">Generate the first page to save keywords.</p>
            <% end %>
          </div>
        </.db_state_card>
      </div>
    </div>
    """
  end

  # ─── Articles ─────────────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :route_params, :map, default: %{}
  attr :articles, :list, default: []

  defp page_articles(assigns) do
    assigns =
      assign(
        assigns,
        :batch_generation_job_id,
        Map.get(assigns.route_params, "bulk_generation_job_id")
      )

    ~H"""
    <div class="db-page">
      <.db_page_header title="Articles">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_articles)} />
          <.salad_button navigate={dashboard_path(@site_id, :new_article)}>+ New Article</.salad_button>
        </:actions>
      </.db_page_header>

      <.db_state_card :if={@batch_generation_job_id} eyebrow="Batch filter" icon="sparkles" title="Showing one generated batch" body="These articles were created in the latest immediate generation run.">
        <div class="db-state-card__actions">
          <.salad_button navigate={dashboard_path(@site_id, :articles)}>Show all articles</.salad_button>
        </div>
      </.db_state_card>

      <%= if Enum.empty?(@articles) do %>
        <.db_empty_state icon="layout-grid" title={if(@batch_generation_job_id, do: "No batch articles yet", else: "No articles yet")} body={if(@batch_generation_job_id, do: "This batch did not create any articles.", else: "Create your first article from a keyword, topic, brief, or YouTube video.") }>
          <:actions>
            <.salad_button navigate={dashboard_path(@site_id, :new_article)}>Create first article</.salad_button>
          </:actions>
        </.db_empty_state>
      <% else %>
        <div class="db-card">
          <.salad_table class="salad-table-shell--articles">
            <:header>
              <th>Title</th>
              <th>Status</th>
              <th>Source</th>
              <th>Words</th>
              <th>SEO Score</th>
              <th>Updated</th>
              <th>Actions</th>
            </:header>

            <:row :for={article <- @articles}>
              <tr data-article-id={article.id}>
                <td><strong><%= article.title %></strong></td>
                <td>
                  <span class={"db-badge #{article_status_badge_class(article.status)}"}>
                    <%= String.capitalize(article.status || "draft") %>
                  </span>
                </td>
                <td class="salad-table__muted"><%= article_source_label(article.source_type) %></td>
                <td class={"db-stat #{if (article.word_count || 0) > 0, do: "", else: "db-stat--muted"}"}>
                  <%= format_word_count(article.word_count) %>
                </td>
                <td class={"db-stat #{seo_score_class(article.seo_score)}"}>
                  <%= if (article.seo_score || 0) > 0, do: "#{article.seo_score}/100", else: "—" %>
                </td>
                <td class="salad-table__muted"><%= article.updated_at |> DateTime.to_date() %></td>
                <td>
                  <div class="salad-table__actions">
                    <.salad_button size="sm" variant="secondary" navigate={article_editor_path(article)}>Open draft</.salad_button>
                  </div>
                </td>
              </tr>
            </:row>
          </.salad_table>

          <.db_table_pagination />
        </div>
      <% end %>
    </div>
    """
  end

  attr :site_id, :string, default: nil
  attr :site, :map, default: nil
  attr :workspace, :map, required: true
  attr :article_form, :any, required: true
  attr :article_keyword_results, :list, default: []
  attr :article_keyword_page_number, :integer, default: 1
  attr :article_selected_keywords, :list, default: []

  defp page_new_article(assigns) do
    selected_keywords = normalize_article_keywords(assigns.article_selected_keywords)
    primary_keyword = normalize_article_form_text(assigns.article_form[:title].value)

    assigns =
      assigns
      |> assign(:article_selected_keywords, selected_keywords)
      |> assign(:article_primary_keyword, primary_keyword)
      |> assign(
        :article_primary_keyword_selected,
        article_primary_keyword_selected?(primary_keyword, selected_keywords)
      )
      |> assign(:selected_keyword_count, length(selected_keywords))

    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title">New Article</h1>
        <div class="db-page-header__actions">
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_new_article)} />
        </div>
      </div>
      <%= if @site_id do %>
        <div class="db-card-grid db-card-grid--article-create">
          <.form for={@article_form} class="db-card db-card--form" phx-change="change_article" phx-submit="create_article">
            <div class="db-card__header">
              <div>
                <p class="db-state-card__eyebrow">Start with keywords</p>
                <h2 class="db-card__title">Create the article shell from saved research</h2>
              </div>
              <span class="db-status-pill db-status-pill--neutral"><%= @site.name %></span>
            </div>

            <p class="db-label">Title</p>
            <input class="db-input" type="text" name={@article_form[:title].name} value={@article_form[:title].value} placeholder="Choose the article title" />
            <.field_errors field={@article_form[:title]} />

            <p class="db-label">Slug</p>
            <input class="db-input" type="text" name={@article_form[:slug].name} value={@article_form[:slug].value} placeholder="Generated automatically from the title" readonly />
            <p class="db-field-hint">The slug updates automatically as you edit the title.</p>

            <p class="db-label">Length</p>
            <select class="db-input" name={@article_form[:target_word_count].name}>
              <option value="2000" selected={@article_form[:target_word_count].value == 2000}>Long · 2,000 words · 1.0 credits</option>
              <option value="700" selected={@article_form[:target_word_count].value == 700}>Short · 700 words · 0.5 credits</option>
            </select>
            <.field_errors field={@article_form[:target_word_count]} />

            <p class="db-label">SEO country</p>
            <div class="db-tier-chips">
              <%= for country <- ArticleLocalization.countries() do %>
                <label class={"db-chip#{if @article_form[:country].value == country.code, do: " db-chip--active", else: ""}"}>
                  <input class="db-choice-input" type="radio" name={@article_form[:country].name} value={country.code} checked={@article_form[:country].value == country.code} />
                  <span class={[ArticleLocalization.flag_class(country.code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
                  <span><%= country.label %></span>
                </label>
              <% end %>
            </div>
            <.field_errors field={@article_form[:country]} />

            <p class="db-label">Generation locale</p>
            <div class="db-tier-chips">
              <%= for locale <- ArticleLocalization.locales() do %>
                <label class={"db-chip#{if @article_form[:locale].value == locale.code, do: " db-chip--active", else: ""}"}>
                  <input class="db-choice-input" type="radio" name={@article_form[:locale].name} value={locale.code} checked={@article_form[:locale].value == locale.code} />
                  <span class={[ArticleLocalization.flag_class(locale.country_code), "phoenix-shared__flag-icon-sm"]} aria-hidden="true"></span>
                  <span><%= locale.label %></span>
                </label>
              <% end %>
            </div>
            <.field_errors field={@article_form[:locale]} />

            <p class="db-label">Model</p>
            <select class="db-input" name={@article_form[:generation_model].name}>
              <%= for model <- ArticleGeneration.available_models_for_plan(@workspace.plan_key) do %>
                <option value={model} selected={@article_form[:generation_model].value == model}><%= model %></option>
              <% end %>
            </select>
            <.field_errors field={@article_form[:generation_model]} />

            <p class="db-label">Visual source</p>
            <select class="db-input" name={@article_form[:visual_source].name}>
              <option value="ai" selected={@article_form[:visual_source].value == "ai"}>AI images</option>
              <option value="stock" selected={@article_form[:visual_source].value == "stock"}>Stock images</option>
            </select>
            <.field_errors field={@article_form[:visual_source]} />

            <p class="db-label">Visual count</p>
            <select class="db-input" name={@article_form[:images_per_article].name}>
              <option value="1" selected={to_string(@article_form[:images_per_article].value) == "1"}>1 (cover only)</option>
              <option value="3" selected={to_string(@article_form[:images_per_article].value) == "3"}>3 (cover + 2 in article)</option>
              <option value="5" selected={to_string(@article_form[:images_per_article].value) == "5"}>5 (cover + 4)</option>
            </select>
            <.field_errors field={@article_form[:images_per_article]} />

            <input type="hidden" name={@article_form[:keywords_csv].name} value={Enum.join(@article_selected_keywords, ", ")} />

            <div class="db-state-card db-state-card--inset db-selected-keyword-panel">
              <div class="db-selected-keyword-panel__head">
                <div>
                  <p class="db-state-card__eyebrow">Selected keyword set</p>
                  <h3 class="db-selected-keyword-panel__title">
                    <%= selected_keyword_count_label(@selected_keyword_count) %>
                  </h3>
                </div>

                <span class={[
                  "db-status-pill",
                  if(@article_primary_keyword_selected,
                    do: "db-status-pill--success",
                    else: "db-status-pill--neutral"
                  )
                ]}>
                  <%= if @article_primary_keyword_selected, do: "Primary ready", else: "Choose primary" %>
                </span>
              </div>

              <p class="db-selected-keyword-panel__body">
                Choose the exact keywords you want attached to this brief. Mark one as primary so the draft starts from the clearest search intent.
              </p>

              <%= if @article_selected_keywords == [] do %>
                <div class="db-selected-keyword-empty">
                  <p class="db-selected-keyword-empty__title">No keywords selected yet</p>
                  <p class="db-selected-keyword-empty__body">Add keywords from the library on the right. The first selected keyword can seed the draft title, and you can switch the primary keyword at any time.</p>
                </div>
              <% else %>
                <div class="db-selected-keyword-list">
                  <%= for keyword <- @article_selected_keywords do %>
                    <.db_selected_keyword_item
                      keyword={keyword}
                      primary_keyword={@article_primary_keyword}
                    />
                  <% end %>
                </div>
              <% end %>
            </div>
            <.field_errors field={@article_form[:keywords_csv]} />

            <p class="db-field-hint">The article editor opens next. It keeps the selected model, requested length, and the full keyword set available for draft generation and rewrite.</p>

            <div class="db-state-card__actions">
              <.salad_button type="submit" phx-disable-with="Creating article shell...">Open Article Editor</.salad_button>
            </div>
          </.form>

          <.db_state_card
            eyebrow="Keyword library"
            icon="search"
            title="Select keywords across saved research pages"
            body="Pull precise opportunities into the brief, then decide which keyword should lead as the primary intent."
          >
            <%= if @article_keyword_results == [] do %>
              <div class="db-table-empty">
                <div class="db-table-empty__head">
                  <span class="db-table-empty__title">No keyword rows yet</span>
                  <span class="db-status-pill db-status-pill--warning">Generate research first</span>
                </div>
                <p class="db-table-empty__body">Open keyword research for this site, generate a page, then come back here to build the article from saved opportunities.</p>
                <.salad_button variant="ghost" navigate={dashboard_path(@site_id, :keyword_research)}>Open Keyword Research</.salad_button>
              </div>
            <% else %>
              <div class="db-keyword-picker-toolbar">
                <span class="db-status-pill db-status-pill--neutral">Page <%= @article_keyword_page_number %></span>
                <span class="db-status-pill db-status-pill--neutral"><%= length(@article_keyword_results) %> keywords loaded</span>
              </div>

              <div class="db-keyword-picker-list">
                <%= for row <- @article_keyword_results do %>
                  <.db_keyword_picker_row
                    keyword={row.keyword}
                    volume={row.volume}
                    priority_score={row.priority_score}
                    kd={row.difficulty}
                    article_selected_keywords={@article_selected_keywords}
                    primary_keyword={@article_primary_keyword}
                  />
                <% end %>
              </div>

              <.db_table_pagination
                click_event="load_article_keyword_page"
                current_page={@article_keyword_page_number}
                previous_page={if @article_keyword_page_number > 1, do: @article_keyword_page_number - 1}
                next_page={@article_keyword_page_number + 1}
                previous_loading_text="Loading previous keyword page..."
                next_loading_text="Loading next keyword page..."
                page_loading_text="Loading keyword page..."
              />
            <% end %>
          </.db_state_card>
        </div>
      <% else %>
        <.db_no_site_selected />
      <% end %>
    </div>
    """
  end

  attr :route_params, :map, required: true
  attr :site_id, :string, default: nil
  attr :site, :any, default: nil
  attr :workspace, :map, required: true
  attr :workspace_settings, :map, required: true
  attr :article, :map, required: true
  attr :article_versions, :list, default: []
  attr :socket, :map, required: true

  defp page_article_detail(assigns) do
    assigns = assign_new(assigns, :article_editor_sync_status, fn -> "synced" end)

    ~H"""
    <div class="db-page db-page--article-editor">
      <.db_page_header title="Article Editor">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_article_detail)} />
          <span class="db-status-pill db-status-pill--neutral">Draft shell</span>
        </:actions>
      </.db_page_header>

      <div class="article-editor-page-grid">
        <div class="article-editor-page-grid__main">
          <.svelte
            name="ArticleEditor"
            props={article_editor_props(@article, @article_versions, @site_id, @site, @workspace, @workspace_settings, Map.get(@socket.assigns, :generation_status) || "idle")}
            socket={@socket}
            ssr={false}
          >
            <:loading>
              <div class="db-card db-card--form dashboard-page-live__article-editor-shell">
                <.db_skeleton_lines count={10} />
              </div>
            </:loading>
          </.svelte>
        </div>

        <aside class="article-editor-page-grid__aside">
          <form class="db-state-card" phx-submit="article_action">
            <input type="hidden" name="provider" value={article_publish_provider(@site, @site_id, @workspace.id)} />
            <input type="hidden" name="content_markdown" value={article_content_markdown(@article)} />
            <input type="hidden" name="content_html" value={article_content_html(@article)} />
            <input type="hidden" name="keywords" value={Enum.join(Map.get(@article, :keywords) || [], ", ")} />
            <input type="hidden" name="target_word_count" value={Map.get(@article, :target_word_count) || 2000} />
            <input type="hidden" name="provider_model" value={Map.get(@article, :generation_model) || workspace_generation_model(@workspace, @workspace_settings)} />

            <div class="db-state-card__copy">
              <p class="db-state-card__eyebrow">Workflow</p>
              <h2 class="db-state-card__title">Draft, review, then publish</h2>
              <p class="db-state-card__body">Use the editor bar to draft and revise. This panel saves and publishes.</p>
            </div>

            <div class="db-status-list">
              <div class="db-status-list__item">
                <div>
                  <div class="db-status-list__label">Article reference</div>
                  <div class="db-status-list__note"><%= Map.get(@route_params, "article_id", "—") %></div>
                </div>
                <span class="db-status-pill db-status-pill--neutral">Live editor</span>
              </div>
              <div class="db-status-list__item">
                <div>
                    <div class="db-status-list__label">Optimize</div>
                    <div class="db-status-list__note">Requires more than 100 words in the markdown body.</div>
                </div>
                <.salad_button
                  id="article-editor-optimization-pass"
                  variant="ghost"
                  type="submit"
                  name="action"
                  value="seo_pass"
                  disabled={article_markdown_word_count(@article) <= 100}
                  phx-disable-with="Optimizing..."
                >
                  Optimize
                </.salad_button>
              </div>
            </div>

            <div class="db-state-card__actions">
              <.salad_button
                id="article-editor-sync-state"
                class={"db-status-pill " <> article_editor_sync_status_class(@article_editor_sync_status)}
                size="sm"
                variant="neutral"
                type="button"
              >
                <%= article_editor_sync_status_label(@article_editor_sync_status) %>
              </.salad_button>
              <.salad_button id="article-editor-publish" type="submit" name="action" value="publish" phx-disable-with="Publishing...">Publish</.salad_button>
            </div>
          </form>

          <.db_state_card
            eyebrow="What appears here"
            icon="sparkles"
            title="The task bar keeps the generation state honest"
            body="When the keywords, requested length, selected model, or body content diverge from the last generated version, rewrite becomes available again."
          >
            <ul class="db-check-list">
              <li>The sync state button flips between unsynced, syncing, and synced as the editor saves.</li>
              <li>The keyword chip field accepts CSV-style input, so typing and pressing Enter can add one or more terms at once.</li>
              <li>The cover image stays fixed to the article cover, while OG images remain reserved for sharing metadata.</li>
              <li>The image source switch chooses between AI-generated images and stock images.</li>
            </ul>
          </.db_state_card>
        </aside>
      </div>
    </div>
    """
  end

  # ─── YouTube to Blog ─────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :youtube_form, :any, required: true
  attr :youtube_articles, :list, default: []
  attr :youtube_article_page_number, :integer, default: 1
  attr :youtube_article_next_page, :integer, default: nil

  defp page_youtube_to_blog(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Video to Blog">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_youtube_to_blog)} />
        </:actions>
      </.db_page_header>

      <div class="db-card db-yt-create-card dashboard-page-live__yt-create-card">
        <div class="db-yt-create-card__info">
          <strong class="db-yt-create-card__title">Create from video</strong>
          <p class="db-yt-create-card__desc">Start from a YouTube video and create a draft.</p>
        </div>
        <div class="db-yt-create-card__meta">
          <.ui_icon name="play" class="db-yt-create-card__play" />
          <span class="db-badge db-badge--lime">Automated</span>
        </div>
      </div>

      <%= if @site_id do %>
        <.form
          for={@youtube_form}
          class="db-card db-card--form db-yt-workbench dashboard-page-live__yt-workbench"
          phx-change="change_youtube_import"
          phx-submit="import_youtube"
        >
          <div class="db-yt-workbench__main">
            <div>
              <p class="db-state-card__eyebrow">Video source</p>
              <h2 class="db-yt-workbench__title">Paste a YouTube URL and create a draft</h2>
              <p class="db-yt-workbench__body">
                We’ll use the video title to create your draft.
              </p>
            </div>

            <div class="db-input-row db-input-row--panel">
              <.ui_icon name="link" class="db-input-row__icon" />
              <input class="db-input" type="text" inputmode="url" name={@youtube_form[:urls].name} value={@youtube_form[:urls].value} placeholder="Paste YouTube URL here..." required />
            </div>
            <.field_errors field={@youtube_form[:urls]} />

            <div class="db-step-bar db-step-bar--numbered">
              <span class="db-step db-step--active"><strong>1</strong> Get details</span>
              <span class="db-step"><strong>2</strong> Link draft</span>
              <span class="db-step"><strong>3</strong> Open editor</span>
            </div>
          </div>

          <div class="db-yt-submit-card">
            <p class="db-state-card__eyebrow">Draft shell</p>
            <h3 class="db-state-card__title">Create a clean draft</h3>
            <p class="db-state-card__body">
              Your draft appears below with the video title.
            </p>
            <.salad_button class="db-yt-submit-card__button" type="submit" phx-disable-with="Creating draft...">
              <.ui_icon name="settings" class="button__icon" /> Create Draft
            </.salad_button>
          </div>
        </.form>

        <div class="db-card">
          <h2 class="db-card__title db-card__title--with-icon"><.ui_icon name="file-text" class="db-card__title-icon" /> Article Drafts</h2>
          <%= if Enum.empty?(@youtube_articles) do %>
            <div class="db-empty-state db-empty-state--sm">
              <.ui_icon name="play" class="db-empty-state__icon" />
              <p class="db-empty-state__title">No YouTube drafts yet</p>
              <p class="db-empty-state__body">Paste a YouTube URL above to create the first article draft for this site.</p>
            </div>
          <% else %>
            <.salad_table class="salad-table-shell--youtube-imports">
              <:header>
                <th>Title</th>
                <th>Channel</th>
                <th>Status</th>
                <th>Actions</th>
              </:header>

              <:row :for={article <- @youtube_articles}>
                <tr data-youtube-article-id={article.id}>
                  <td><strong><%= article.title %></strong></td>
                  <td class="salad-table__muted"><%= article.channel_name || "Unknown channel" %></td>
                  <td>
                    <span class={"db-badge #{article_status_badge_class(article.status)}"}>
                      <%= String.capitalize(article.status || "draft") %>
                    </span>
                  </td>
                  <td>
                    <div class="salad-table__actions">
                      <.salad_button size="sm" variant="secondary" navigate={article_editor_path(article)}>Open draft</.salad_button>
                      <.salad_button size="sm" variant="ghost" href={article.source_url} target="_blank" rel="noopener noreferrer">Open video</.salad_button>
                    </div>
                  </td>
                </tr>
              </:row>
            </.salad_table>

            <.db_table_pagination
              click_event="load_youtube_article_page"
              current_page={@youtube_article_page_number}
              next_page={@youtube_article_next_page}
              page_numbers={Enum.reject([@youtube_article_page_number, @youtube_article_next_page], &is_nil/1)}
            />
          <% end %>
        </div>
      <% else %>
        <.db_no_site_selected />
      <% end %>
    </div>
    """
  end

  # ─── Bulk Generate ────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :workspace, :map, required: true
  attr :article_form, :any, required: true
  attr :content_schedules, :list, default: []
  attr :bulk_generate_modal, :string, default: nil
  attr :bulk_keywords_form, :any, default: nil
  attr :bulk_keywords_selected, :list, default: []
  attr :bulk_keyword_pool, :list, default: []
  attr :bulk_youtube_form, :any, default: nil
  attr :bulk_generation_result, :any, default: nil

  defp page_bulk_generate(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Bulk Generate">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_bulk_generate)} />
          <.salad_button variant="ghost" type="button" phx-click="open_bulk_keywords_modal">+ Start with Keywords</.salad_button>
          <.salad_button type="button" phx-click="open_bulk_youtube_modal">+ Start with YouTube</.salad_button>
        </:actions>
      </.db_page_header>

      <.db_bulk_keywords_modal
        :if={@bulk_generate_modal == "keywords"}
        workspace={@workspace}
        bulk_keywords_form={@bulk_keywords_form}
        bulk_keywords_selected={@bulk_keywords_selected}
        bulk_keyword_pool={@bulk_keyword_pool}
        immediate_mode={true}
      />

      <.db_bulk_youtube_modal
        :if={@bulk_generate_modal == "youtube"}
        workspace={@workspace}
        bulk_youtube_form={@bulk_youtube_form}
        immediate_mode={true}
      />

      <%= if @bulk_generation_result do %>
        <% articles = Map.get(@bulk_generation_result, :articles, []) %>
        <% batch_id = Map.get(@bulk_generation_result, :batch_id) %>
        <% source_type = Map.get(@bulk_generation_result, :source_type) %>
        <% generated_at = Map.get(@bulk_generation_result, :generated_at) %>
        <% credits_used = Map.get(@bulk_generation_result, :credits_used, length(articles)) %>

        <div class="db-zero-grid">
          <.db_state_card
            eyebrow="Latest batch"
            icon="sparkles"
            title={"#{length(articles)} drafts ready"}
            body={
              case source_type do
                "youtube" -> "Created from the pasted video URLs."
                _ -> "Created from the selected keywords."
              end
            }
          >
            <div class="db-empty-stack">
              <span class="db-status-pill db-status-pill--success">Batch ready</span>
              <div class="db-state-card__actions">
                <.salad_button navigate={dashboard_path(@site_id, :articles) <> "?bulk_generation_job_id=#{batch_id}"}>
                  View articles
                </.salad_button>
                <.salad_button variant="ghost" type="button" phx-click="open_bulk_keywords_modal">Generate more</.salad_button>
              </div>
            </div>
          </.db_state_card>

          <div class="db-card">
            <div class="db-card__header">
              <h2 class="db-card__title">Batch summary</h2>
              <span class="db-status-pill db-status-pill--neutral">Ready</span>
            </div>

            <.salad_table class="salad-table-shell--bulk-generated-batches">
              <:header>
                <th>Task ID</th>
                <th>Articles</th>
                <th>Credits</th>
                <th>Status</th>
                <th>Created at</th>
              </:header>

              <:row>
                <tr data-batch-id={batch_id}>
                  <td><strong><%= batch_id %></strong></td>
                  <td><%= length(articles) %></td>
                  <td><%= format_bulk_credits(credits_used) %></td>
                  <td><span class="db-badge db-badge--success">Ready</span></td>
                  <td class="salad-table__muted"><%= format_schedule_timestamp(generated_at) %></td>
                </tr>
              </:row>
            </.salad_table>

            <div class="db-state-card db-state-card--inset phoenix-shared__mt-16">
              <p class="db-state-card__eyebrow">Drafts</p>
              <ul class="db-check-list">
                <li :for={article <- articles}><strong><%= article.title %></strong> <span>· <%= article_source_label(article.source_type) %></span></li>
              </ul>
            </div>
          </div>
        </div>
      <% else %>
        <div class="db-zero-grid">
          <.db_state_card
            eyebrow="Batch"
            icon="arrow-up-down"
            title="No batches yet"
            body="Generate batches immediately."
          >
            <div class="db-table-empty">
              <div class="db-table-empty__head">
                <span class="db-table-empty__title">Task ID · Articles · Credits · Status · Created at</span>
                <span class="db-status-pill db-status-pill--neutral">Batch empty</span>
              </div>
              <p class="db-table-empty__body">Choose keywords or YouTube and generate drafts now.</p>
            </div>
          </.db_state_card>

          <.db_state_card
            eyebrow="Readiness"
            icon="check"
            title="Prepare your batch"
            body="This works best after the site has topics and a destination."
          >
            <ul class="db-check-list">
              <li>Use saved keywords for multiple briefs.</li>
              <li>Use YouTube when a video should become a draft.</li>
              <li>Set the article length and visuals before you generate.</li>
            </ul>
          </.db_state_card>
        </div>
      <% end %>
    </div>
    """
  end

  # ─── Auto Blogging ────────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :workspace, :map, required: true
  attr :article_form, :any, required: true
  attr :content_schedules, :list, default: []
  attr :bulk_generate_modal, :string, default: nil
  attr :bulk_keywords_form, :any, default: nil
  attr :bulk_keywords_selected, :list, default: []
  attr :bulk_keyword_pool, :list, default: []
  attr :bulk_youtube_form, :any, default: nil

  defp page_auto_blogging(assigns) do
    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title">Auto Blogging</h1>
        <div class="db-page-header__actions">
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_auto_blogging)} />
          <.salad_button variant="ghost" type="button" phx-click="open_bulk_keywords_modal">+ Start with Keywords</.salad_button>
          <.salad_button type="button" phx-click="open_bulk_youtube_modal">+ Start with YouTube</.salad_button>
        </div>
      </div>

      <.db_bulk_keywords_modal
        :if={@bulk_generate_modal == "keywords"}
        article_form={@article_form}
        workspace={@workspace}
        bulk_keywords_form={@bulk_keywords_form}
        bulk_keywords_selected={@bulk_keywords_selected}
        bulk_keyword_pool={@bulk_keyword_pool}
      />

      <.db_bulk_youtube_modal
        :if={@bulk_generate_modal == "youtube"}
        article_form={@article_form}
        workspace={@workspace}
        bulk_youtube_form={@bulk_youtube_form}
      />

      <p class="db-page-subtitle">Track AI-AutoBlogging scheduled content</p>

      <div class="db-zero-grid">
        <.db_state_card :if={Enum.empty?(@content_schedules)}
          eyebrow="Automation queue"
          icon="repeat"
          title="No auto-blogging schedule is running"
          body="The scheduler stays blank until this site has a batch source, cadence, and publishing destination to operate against."
        >
          <div class="db-empty-stack">
            <span class="db-status-pill db-status-pill--neutral">No scheduled jobs</span>
            <.db_empty_state
              size="sm"
              icon="repeat"
              title="No automation has been scheduled"
              body="Auto-blogging only shows live schedules after you connect a real topic source and cadence for this site."
            />
          </div>
        </.db_state_card>

        <div :if={not Enum.empty?(@content_schedules)} class="db-card">
          <div class="db-card__header">
            <h2 class="db-card__title">Automation queue</h2>
            <span class="db-status-pill db-status-pill--neutral"><%= length(@content_schedules) %> schedules</span>
          </div>

          <.salad_table class="salad-table-shell--automation-schedules">
            <:header>
              <th>Source</th>
              <th>Details</th>
              <th>Cadence</th>
              <th>Next run</th>
              <th>Status</th>
              <th>Actions</th>
            </:header>

            <:row :for={schedule <- @content_schedules}>
              <tr data-schedule-id={schedule.id}>
                <td><strong><%= content_schedule_source_label(schedule) %></strong></td>
                <td class="salad-table__muted"><%= content_schedule_details(schedule) %></td>
                <td><span class="db-badge db-badge--neutral"><%= schedule.cadence %></span></td>
                <td class="salad-table__muted"><%= content_schedule_next_run(schedule) %></td>
                <td>
                  <span class={"db-badge " <> content_schedule_status_badge_class(schedule)}>
                    <%= content_schedule_status_label(schedule) %>
                  </span>
                </td>
                <td>
                  <div class="salad-table__actions">
                    <.salad_button
                      size="sm"
                      variant="ghost"
                      type="button"
                      phx-click="toggle_schedule_enabled"
                      phx-disable-with={content_schedule_toggle_loading_text(schedule)}
                      phx-value-schedule_id={schedule.id}
                    >
                      <%= content_schedule_toggle_label(schedule) %>
                    </.salad_button>
                  </div>
                </td>
              </tr>
            </:row>
          </.salad_table>

          <.db_table_pagination />
        </div>

        <.db_state_card
          eyebrow="Next steps"
          icon="arrow-right"
          title="Turn the scheduler on with real inputs"
          body="Auto-blogging is most useful after the content pipeline already has topics to work from."
        >
          <ul class="db-check-list">
            <li>Research or import topics first so the system has a live source queue.</li>
            <li>Review the first generated drafts manually before switching to a recurring cadence.</li>
            <li>Use Bulk Generate to confirm your queue structure before enabling automation.</li>
          </ul>
        </.db_state_card>
      </div>
    </div>
    """
  end

  # ─── AI Visibility ────────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :visibility_result, :any, default: nil

  defp page_ai_visibility(assigns), do: AiVisibilityPage.page_ai_visibility(assigns)

  # ─── Analytics ────────────────────────────────────────────────────────────────

  attr :site, :map, default: nil
  attr :site_id, :string, default: nil
  attr :analytics_summary, :map, default: nil
  attr :gsc_properties, :list, default: []
  attr :socket, :any, default: nil

  defp page_analytics(assigns) do
    ~H"""
    <div class="db-page">
      <.db_page_header title="Analytics">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_analytics)} />
          <.salad_button :if={@site_id} type="button" phx-click="open_gsc_connect_modal">
            <%= if @gsc_properties == [], do: "Connect Search Console", else: "Manage Search Console" %>
          </.salad_button>
        </:actions>
      </.db_page_header>

      <%= if @site_id do %>
        <%= if @gsc_properties != [] do %>
          <p class="db-page-subtitle">
            Tracking <%= length(@gsc_properties) %> connected Search Console <%= if length(@gsc_properties) == 1, do: "property", else: "properties" %> for <%= @site.name %>.
          </p>

          <div class="db-card db-card--form db-connected-properties-card">
            <div class="db-card__header">
              <h2 class="db-card__title">Connected properties</h2>
              <span class="db-status-pill db-status-pill--neutral"><%= length(@gsc_properties) %> connected</span>
            </div>
            <p class="db-muted">These properties are saved and ready for live Search Console ingestion.</p>
            <div class="db-connected-properties-list">
              <div :for={property <- @gsc_properties} class="db-connected-property-pill">
                <strong><%= property.display_name %></strong>
                <span><%= property.property_id %></span>
              </div>
            </div>
          </div>

          <%= if analytics_summary_has_data?(@analytics_summary) do %>
            <% summary = @analytics_summary %>
            <% kpis = Map.get(summary, :kpis, %{}) %>
            <% series = Map.get(summary, :series, []) %>
            <% top_pages = Map.get(Map.get(summary, :top_pages, %{}), "items", []) |> Enum.take(5) %>
            <% top_queries = Map.get(Map.get(summary, :top_queries, %{}), "items", []) |> Enum.take(5) %>

            <div class="db-kpi-row">
              <.db_kpi_card label="Total Visitors" value={Integer.to_string(Map.get(kpis, :clicks, 0))} note="Google Search Console clicks across the current snapshot window" />
              <.db_kpi_card label="Impressions" value={Integer.to_string(Map.get(kpis, :impressions, 0))} note="Verified search appearances from Search Console" />
              <.db_kpi_card label="CTR" value={"#{Float.round(Map.get(kpis, :ctr, 0.0) * 100, 1)}%"} note="Click-through rate from verified snapshots" />
              <.db_kpi_card label="Average Position" value={"#{Float.round(Map.get(kpis, :average_position, 0.0), 1)}"} note="Lower is better for ranking" />
            </div>

            <div class="db-card-grid">
              <.db_state_card
                eyebrow="Traffic proof"
                icon="bar-chart-2"
                title="Interactive visitor trend"
                body="This chart is built from stored Search Console snapshots for the selected site."
              >
                <.svelte
                  name="AnalyticsAreaChart"
                  props={%{
                    series: series,
                    title: "Total visitors",
                    subtitle: "Showing total visitors for the loaded Search Console snapshot window",
                    source_label: "Google Search Console clicks",
                    metric_label: "clicks"
                  }}
                  socket={@socket}
                />
              </.db_state_card>

              <.db_state_card
                eyebrow="SEO evidence"
                icon="sparkles"
                title="Top pages and queries"
                body="These lists are derived from the most recent stored Search Console snapshot."
              >
                <div class="db-card-grid">
                  <div class="db-card db-card--form">
                    <div class="db-card__header">
                      <h3 class="db-card__title">Top pages</h3>
                    </div>
                    <%= if top_pages == [] do %>
                      <p class="db-muted">No pages yet.</p>
                    <% else %>
                      <ul class="db-check-list">
                        <%= for page <- top_pages do %>
                          <li>
                            <strong><%= page["url"] %></strong>
                            <span> <%= page["clicks"] %> clicks</span>
                          </li>
                        <% end %>
                      </ul>
                    <% end %>
                  </div>

                  <div class="db-card db-card--form">
                    <div class="db-card__header">
                      <h3 class="db-card__title">Top queries</h3>
                    </div>
                    <%= if top_queries == [] do %>
                      <p class="db-muted">No queries yet.</p>
                    <% else %>
                      <ul class="db-check-list">
                        <%= for query <- top_queries do %>
                          <li>
                            <strong><%= query["query"] %></strong>
                            <span> <%= query["clicks"] %> clicks</span>
                          </li>
                        <% end %>
                      </ul>
                    <% end %>
                  </div>
                </div>
              </.db_state_card>
            </div>
          <% else %>
            <div class="db-zero-grid">
              <.db_state_card
                eyebrow="Verified snapshots"
                icon="bar-chart-2"
                title="Search Console data will appear here soon."
                body="Connect Search Console to see charts and pages."
              >
                <ul class="db-check-list">
                  <li>The connection is saved.</li>
                  <li>No data yet.</li>
                  <li>Charts stay hidden until data arrives.</li>
                </ul>
              </.db_state_card>
            </div>
          <% end %>
        <% else %>
          <div class="db-zero-grid">
            <.db_state_card
              eyebrow="Connection"
              icon="arrow-up-right"
              title="Google Search Console is not connected"
                body="Connect both domains to see search data."
            >
              <div class="db-empty-stack">
                <span class="db-status-pill db-status-pill--warning">Awaiting connection</span>
                <ul class="db-check-list">
                  <li>Connect the blog domain first.</li>
                  <li>Connect the main site too.</li>
                  <li>Run a sync to load search data.</li>
                </ul>
                <.salad_button type="button" phx-click="open_gsc_connect_modal">Open Search Console setup</.salad_button>
              </div>
            </.db_state_card>

            <.db_state_card
              eyebrow="Performance panels"
              icon="bar-chart-2"
              title="Charts stay empty until source data arrives"
              body="Traffic panels, query tables, and ranking trends only render once the analytics source has real snapshots."
            >
              <.db_empty_state
                size="sm"
                icon="bar-chart-2"
                title="No analytics snapshots yet"
                body="As soon as a live Search Console sync stores real rows for this site, the chart, KPI row, and ranking tables will replace this placeholder."
              />
            </.db_state_card>
          </div>
        <% end %>
      <% else %>
        <.db_no_site_selected />
      <% end %>
    </div>
    """
  end

  # ─── Brand Analysis ───────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :brand_analysis_result, :map, default: nil
  attr :brand_analysis_runs, :list, default: []
  attr :socket, :any, default: nil

  defp page_brand_analysis(assigns) do
    assigns = assign(assigns, :show_manual_scan_actions, @show_manual_scan_actions)

    ~H"""
    <div class="db-page">
      <.db_page_header title="Brand Analysis">
        <:actions>
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_brand_analysis)} />
          <.salad_button :if={not is_nil(@site_id) and @show_manual_scan_actions} type="button" phx-click="refresh_brand_analysis" phx-disable-with="Refreshing...">Refresh analysis</.salad_button>
        </:actions>
      </.db_page_header>

      <div :if={@site_id} class="db-info-banner db-info-banner--violet dashboard-page-live__info-banner--mt-16">
        <span class="db-info-banner__text">Brand checks run weekly. Scale gets daily updates.</span>
        <.link class="db-info-banner__link" navigate={dashboard_path(@site_id, :billing)}>Upgrade to Scale →</.link>
      </div>

      <%= if @site_id do %>
        <%= if @brand_analysis_result do %>
          <% display_keywords = brand_analysis_display_keywords(@brand_analysis_result) %>
          <div class="db-card phoenix-shared__mt-24">
            <div class="db-card__header">
              <h2 class="db-card__title">Latest analysis</h2>
            </div>
            <p class="db-muted phoenix-shared__mb-12"><%= @brand_analysis_result["summary"] %></p>
            <ul class="db-check-list">
              <li>Site: <%= @brand_analysis_result["site_name"] %></li>
              <li>Domain: <%= @brand_analysis_result["primary_domain"] %></li>
              <li>Voice: <%= @brand_analysis_result["brand_voice"] || "Unset" %></li>
              <li>Articles analyzed: <%= @brand_analysis_result["article_count"] %></li>
              <li :if={Map.get(@brand_analysis_result, "saved_at")}>Saved at: <%= format_brand_analysis_saved_at(@brand_analysis_result["saved_at"]) %></li>
              <li :if={Enum.any?(@brand_analysis_result["recent_titles"] || [])}>Recent titles: <%= Enum.join(@brand_analysis_result["recent_titles"], ", ") %></li>
            </ul>
          </div>

          <div class="db-card-grid phoenix-shared__mt-24">
            <div class="db-card db-card--form">
              <div class="db-card__header">
                <h2 class="db-card__title">Analysis trend</h2>
              </div>
              <%= if @brand_analysis_runs == [] do %>
                <p class="db-muted">Run the analysis to create a saved history entry.</p>
              <% else %>
                <.svelte
                  name="AnalyticsAreaChart"
                  props={%{
                    series: brand_analysis_history_series(@brand_analysis_runs),
                    title: "Articles analyzed per run",
                    subtitle: "Saved brand-analysis runs for this site",
                    source_label: "Brand analysis history",
                    metric_label: "articles analyzed"
                  }}
                  socket={@socket}
                />
              <% end %>
            </div>

            <div class="db-card db-card--form">
              <div class="db-card__header">
                <div>
                  <h2 class="db-card__title">Content pillars</h2>
                  <p class="db-muted dashboard-page-live__pillar-note"><%= brand_analysis_pillar_mode_label(@brand_analysis_result) %></p>
                </div>
                <span class="db-status-pill db-status-pill--neutral"><%= brand_analysis_pillar_mode_label(@brand_analysis_result) %></span>
              </div>
              <%= if Enum.any?(display_keywords) do %>
                <div class="db-bar-list">
                  <% keywords = display_keywords %>
                  <%= for pillar <- display_keywords do %>
                    <% count = pillar["count"] %>
                    <div class="db-bar-list__row">
                      <div class="db-bar-list__label">
                        <strong><%= pillar["keyword"] %></strong>
                        <span><%= count %> mentions</span>
                      </div>
                      <div class="db-bar-list__track">
                        <div class="db-bar-list__fill dashboard-page-live__bar-fill" style={"--bar-width: #{brand_analysis_keyword_bar_width(count, keywords)}%;"}></div>
                      </div>
                    </div>
                  <% end %>
                </div>
              <% else %>
                <.db_empty_state
                  icon="sparkles"
                  size="sm"
                  title="No content pillars yet"
                  body={brand_analysis_pillar_empty_state_body(@brand_analysis_result)}
                />
              <% end %>
            </div>
          </div>

          <div class="db-card phoenix-shared__mt-24">
            <div class="db-card__header">
              <h2 class="db-card__title">Previous runs</h2>
            </div>
            <%= if @brand_analysis_runs == [] do %>
              <p class="db-muted">No saved runs yet.</p>
            <% else %>
              <.salad_table class="salad-table-shell--compact">
                <:header>
                  <th>Saved at</th>
                  <th>Articles</th>
                  <th>Summary</th>
                </:header>

                <:row :for={run <- @brand_analysis_runs}>
                  <tr>
                    <td><%= format_brand_analysis_saved_at(run["saved_at"]) %></td>
                    <td><%= run["article_count"] %></td>
                    <td><%= run["summary"] %></td>
                  </tr>
                </:row>
              </.salad_table>
            <% end %>
          </div>
        <% else %>
          <div class="db-zero-grid">
            <.db_state_card
              eyebrow="Voice profile"
              icon="diamond"
              title="No brand analysis yet"
              body="Add a few articles to see your brand voice."
            >
              <div class="db-empty-stack">
                <span class="db-status-pill db-status-pill--neutral">Waiting for content</span>
                <ul class="db-check-list">
                  <li>Publish a few articles first.</li>
                  <li>Set a clear brand voice in site settings.</li>
                  <li>Come back after your first batch is published.</li>
                </ul>
              </div>
            </.db_state_card>

            <.db_state_card
              eyebrow="Inputs needed"
              icon="pencil"
              title="Brand analysis needs articles"
              body="Add articles to see your brand voice."
            >
              <ul class="db-check-list">
                <li>No articles are available yet.</li>
                <li>Publish a few articles first.</li>
                <li>Use this page after your first batch is published.</li>
              </ul>
            </.db_state_card>
          </div>
        <% end %>
      <% else %>
        <.db_no_site_selected />
      <% end %>
    </div>
    """
  end

  # ─── Site Inspector ───────────────────────────────────────────────────────────

  attr :site_id, :string, default: nil
  attr :site_inspector_result, :any, default: nil

  defp page_site_inspector(assigns), do: SiteInspectorPage.page_site_inspector(assigns)

  # ─── Micro Tools ─────────────────────────────────────────────────────────────

  attr :tools, :list, required: true
  attr :tool_filter, :string, required: true
  attr :site_id, :string, default: nil

  defp page_micro_tools(assigns) do
    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title">Content Tools</h1>
        <div class="db-page-header__actions">
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_micro_tools)} />
        </div>
      </div>

      <div class="db-micro-tools-filter">
        <%= for category <- ["all" | Enum.uniq(Enum.map(@tools, & &1.category))] do %>
          <button
            class={"db-chip#{if @tool_filter == category or (@tool_filter == "all" and category == "all"), do: " db-chip--active", else: ""}"}
            type="button"
            phx-click="set_tool_filter"
            phx-value-filter={category}
          >
            <%= if category == "all", do: "All", else: category %>
          </button>
        <% end %>
      </div>

      <div class="db-tools-grid">
        <%= for tool <- Enum.filter(@tools, fn t -> @tool_filter == "all" or t.category == @tool_filter end) do %>
          <.link class="db-tool-card" navigate={dashboard_path(@site_id, {:micro_tool, tool.slug})}>
            <div class={tool_icon_class(tool)}><.db_icon name={tool.icon} /></div>
            <h3 class="db-tool-card__name"><%= tool.name %></h3>
            <p class="db-tool-card__body"><%= tool.body %></p>
          </.link>
        <% end %>
      </div>
    </div>
    """
  end

  attr :tools, :list, required: true
  attr :route_params, :map, required: true
  attr :site_id, :string, default: nil
  attr :tool_result, :any, default: nil

  defp page_micro_tool_detail(assigns) do
    slug = Map.get(assigns.route_params, "slug", "")
    tool = Enum.find(assigns.tools, fn t -> t.slug == slug end)
    assigns = assign(assigns, :tool, tool)

    ~H"""
    <div class="db-page">
      <div class="db-breadcrumb">
        <.link navigate={dashboard_path(@site_id, :micro_tools)}>Micro Tools</.link>
        <span>›</span>
        <span><%= if @tool, do: @tool.name, else: slug %></span>
      </div>

      <%= if @tool do %>
        <div class="db-page-header">
          <div class="db-tool-detail-header">
            <div class={[tool_icon_class(@tool), "db-tool-card__icon--lg"]}><.db_icon name={@tool.icon} /></div>
            <div>
              <h1 class="db-page-title"><%= @tool.name %></h1>
              <p class="db-muted"><%= @tool.body %></p>
            </div>
          </div>
          <div class="db-page-header__actions">
            <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_micro_tool_detail)} />
          </div>
        </div>

        <form class="db-row" phx-submit="run_micro_tool">
          <div class="db-card db-col-2-3">
            <h2 class="db-card__title">Add details</h2>
            <p class="db-label-sm">Add a few details to get started.</p>

            <p class="db-label">Product name</p>
            <input class="db-input" type="text" name="input[product]" placeholder="" />

            <p class="db-label">Product description</p>
            <textarea class="db-input db-textarea" rows="4" name="input[content]" placeholder=""></textarea>

            <p class="db-label">Language</p>
            <select class="db-input" name="input[language]">
              <option>English (US)</option>
              <option>English (UK)</option>
              <option>Spanish</option>
              <option>French</option>
            </select>

            <.salad_button type="submit" class="phoenix-shared__mt-8" phx-disable-with="Generating...">
              Generate
            </.salad_button>
            <p class="db-muted dashboard-page-live__help-text">Uses 1 article credit.</p>
          </div>

          <div class="db-card db-col-1-3">
            <h2 class="db-card__title">Results</h2>
            <%= if @tool_result do %>
              <%= if micro_tool_description(@tool_result) do %>
                <div class="db-empty-state db-empty-state--sm">
                  <p class="db-label-sm">Search snippet</p>
                  <p class="db-empty-state__body"><%= micro_tool_description(@tool_result) %></p>
                </div>
              <% else %>
                <%= if density = micro_tool_keyword_density_result(@tool_result) do %>
                  <div class="db-empty-state db-empty-state--sm">
                    <p class="db-label-sm">Keyword density</p>
                    <p class="db-empty-state__body">
                      <strong><%= density.keyword %></strong> appears <%= density.count %> <%= if density.count == 1, do: "time", else: "times" %>.
                    </p>
                    <p class="db-label-sm">Score</p>
                    <p class="db-empty-state__body"><%= density.score %>/100</p>
                  </div>
                <% else %>
                  <pre class="db-empty-state db-empty-state--sm phoenix-shared__pre-wrap"><%= inspect(@tool_result, pretty: true) %></pre>
                <% end %>
              <% end %>
            <% else %>
              <div class="db-empty-state db-empty-state--sm">
                <p class={tool_icon_class(@tool)}><.db_icon name={@tool.icon} /></p>
                <p class="db-empty-state__body">Results will appear here after you generate.</p>
              </div>
            <% end %>
          </div>
        </form>
      <% else %>
        <div class="db-empty-state">
          <p class="db-empty-state__title">Tool not found</p>
          <.salad_button variant="ghost" navigate={dashboard_path(@site_id, :micro_tools)}>← Back to tools</.salad_button>
        </div>
      <% end %>
    </div>
    """
  end

  @spec micro_tool_description(map() | nil) :: String.t() | nil
  defp micro_tool_description(%{output: %{description: description}}) when is_binary(description),
    do: description

  defp micro_tool_description(_), do: nil

  @spec micro_tool_keyword_density_result(map() | nil) ::
          %{keyword: String.t(), count: non_neg_integer(), score: non_neg_integer()} | nil
  defp micro_tool_keyword_density_result(%{output: %{keyword: keyword, count: count}} = result)
       when is_binary(keyword) and is_integer(count) do
    %{keyword: keyword, count: count, score: Map.get(result, :score, Map.get(result, "score", 0))}
  end

  defp micro_tool_keyword_density_result(
         %{"output" => %{"keyword" => keyword, "count" => count}} = result
       )
       when is_binary(keyword) and is_integer(count) do
    %{keyword: keyword, count: count, score: Map.get(result, "score", Map.get(result, :score, 0))}
  end

  defp micro_tool_keyword_density_result(_), do: nil

  @spec tool_icon_class(map()) :: [String.t()]
  defp tool_icon_class(tool) do
    [
      "db-tool-card__icon",
      "db-tool-card__icon--#{Map.get(tool, :icon_tone, "default")}"
    ]
  end

  # ─── Integrations ─────────────────────────────────────────────────────────────

  attr :integrations, :list, required: true
  attr :site_id, :string, default: nil

  defp page_integrations(assigns) do
    ~H"""
    <div class="db-page">
      <div class="db-page-header">
        <h1 class="db-page-title">Integrations</h1>
        <div class="db-page-header__actions">
          <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_integrations)} />
        </div>
      </div>

      <.db_state_card
        eyebrow="Connection status"
        icon="arrow-left-right"
        title={if is_nil(@site_id), do: "Choose a site to connect integrations.", else: "No integrations connected"}
        body={if is_nil(@site_id), do: "No integrations are assumed to be connected.", else: "No integrations are assumed to be connected."}
      />

      <div class="db-integration-grid">
        <%= for integration <- @integrations do %>
          <div class="db-integration-card">
            <div class="db-integration-card__header">
              <span class="db-integration-card__icon"><%= integration.icon %></span>
              <div>
                <h3 class="db-integration-card__name"><%= integration.name %></h3>
                <span class="db-badge db-badge--neutral"><%= integration.category %></span>
              </div>
              <span class="db-integration-card__status">Not connected</span>
            </div>
            <p class="db-integration-card__body"><%= integration.body %></p>
            <.salad_button navigate={dashboard_path(@site_id, {:integration, integration.slug})}>
              Connect <%= integration.name %>
            </.salad_button>
          </div>
        <% end %>
      </div>
    </div>
    """
  end

  attr :integrations, :list, required: true
  attr :route_params, :map, required: true
  attr :site_id, :string, default: nil
  attr :integration_form, :any, required: true

  defp page_integration_detail(assigns) do
    slug = Map.get(assigns.route_params, "provider", "")
    integration = Enum.find(assigns.integrations, fn i -> i.slug == slug end)
    assigns = assign(assigns, :integration, integration)

    ~H"""
    <div class="db-page">
      <%= cond do %>
        <% @integration -> %>
        <div class="db-page-header">
          <h1 class="db-page-title">Connect <%= @integration.name %></h1>
          <div class="db-page-header__actions">
            <.db_page_learn_bar help_url={DashboardHelp.article_url(:site_integration_detail)} />
          </div>
        </div>
        <.form for={@integration_form} class="db-card db-card--form" phx-change="change_integration" phx-submit="save_integration">
          <%= if @integration.slug == "managed" do %>
            <p class="db-muted">AutoPublish AI hosts this blog directly, so no API key is required for the managed destination.</p>
          <% else %>
            <p class="db-label">API Key</p>
            <input class="db-input" type="text" name={@integration_form[:token].name} value={@integration_form[:token].value} placeholder="Paste your API key" />
            <.field_errors field={@integration_form[:token]} />
          <% end %>
          <p class="db-label">Base URL</p>
          <input class="db-input" type="url" name={@integration_form[:base_url].name} value={@integration_form[:base_url].value} placeholder="https://yourdomain.com" />
          <.field_errors field={@integration_form[:base_url]} />
          <p class="db-label">Label</p>
          <input class="db-input" type="text" name={@integration_form[:label].name} value={@integration_form[:label].value} placeholder="Integration label" />
          <.field_errors field={@integration_form[:label]} />
          <p class="db-label">Default Status</p>
          <select class="db-input" name={@integration_form[:default_status].name}>
            <option value="draft" selected={@integration_form[:default_status].value == "draft"}>Draft</option>
            <option value="publish" selected={@integration_form[:default_status].value == "publish"}>Publish</option>
          </select>
          <.field_errors field={@integration_form[:default_status]} />
          <.salad_button type="submit" phx-disable-with="Saving & testing...">Save & Test</.salad_button>
        </.form>
      <% true -> %>
        <div class="db-empty-state">
          <p class="db-empty-state__title">Integration not found</p>
          <.salad_button variant="ghost" navigate={dashboard_path(@site_id, :integrations)}>← Back</.salad_button>
        </div>
      <% end %>
    </div>
    """
  end

  # ─── Billing ─────────────────────────────────────────────────────────────────

  # ─── Team ────────────────────────────────────────────────────────────────────

  defp page_team(assigns), do: TeamPage.page_team(assigns)

  # ─── Settings ─────────────────────────────────────────────────────────────────

  attr :settings_tab, :string, required: true
  attr :integrations, :list, required: true
  attr :site_id, :string, default: nil
  attr :workspace, :map, required: true
  attr :workspace_settings, :map, default: %{}
  attr :workspace_settings_form, :any, required: true

  defp page_settings(assigns), do: SettingsPage.page_settings(assigns)

  # ─── Assign helpers ──────────────────────────────────────────────────────────

  @spec assign_page(Phoenix.LiveView.Socket.t(), atom(), map()) :: Phoenix.LiveView.Socket.t()
  defp assign_page(socket, action, params) do
    workspace_id = socket.assigns.workspace_id
    workspace = Repo.get!(Workspace, workspace_id)

    socket
    |> assign(:page, action)
    |> assign_new(:sites, fn -> AutopublishAi.Themes.list_sites_for_workspace(workspace_id) end)
    |> assign(:workspace, workspace)
    |> assign(:workspace_settings, Map.get(workspace, :settings) || %{})
    |> assign(:site, load_current_site(workspace_id, socket.assigns.site_id))
    |> assign(:route_params, params)
    |> assign_defaults(action)
    |> assign_page_title()
  end

  @spec session_workspace_id(map()) :: String.t()
  defp session_workspace_id(%{"workspace_id" => workspace_id}) when is_binary(workspace_id),
    do: workspace_id

  defp session_workspace_id(%{workspace_id: workspace_id}) when is_binary(workspace_id),
    do: workspace_id

  defp session_workspace_id(_session), do: raise("dashboard session is missing workspace_id")

  @spec session_user_id(map()) :: String.t() | nil
  defp session_user_id(%{"user_id" => user_id}) when is_binary(user_id), do: user_id
  defp session_user_id(%{user_id: user_id}) when is_binary(user_id), do: user_id
  defp session_user_id(_session), do: nil

  @spec current_site!(Phoenix.LiveView.Socket.t()) :: map()
  defp current_site!(socket) do
    case socket.assigns.site do
      %Site{} = site -> site
      nil -> raise("dashboard action requires site_id")
      other -> raise("unexpected site assign: #{inspect(other)}")
    end
  end

  @spec current_site_id!(Phoenix.LiveView.Socket.t()) :: String.t()
  defp current_site_id!(socket) do
    current_site!(socket).id
  end

  @spec bulk_generate_surface?(Phoenix.LiveView.Socket.t()) :: boolean()
  defp bulk_generate_surface?(socket) do
    socket.assigns.page in [:bulk_generate, :site_bulk_generate]
  end

  @spec assign_defaults(Phoenix.LiveView.Socket.t(), atom()) :: Phoenix.LiveView.Socket.t()
  defp assign_defaults(socket, :billing) do
    socket
    |> assign_defaults(:_default)
    |> assign_new(:billing_period, fn -> "monthly" end)
    |> assign(
      :billing_summary,
      AutopublishAi.Billing.Entitlements.billing_summary(socket.assigns.workspace_id)
    )
  end

  defp assign_defaults(socket, :overview) do
    socket
    |> assign_defaults(:_default)
    |> assign(:overview_counts, load_overview_counts(socket.assigns.workspace_id))
    |> assign(
      :analytics_summary,
      load_analytics_summary(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, action) when action in [:ai_visibility, :site_ai_visibility] do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :visibility_result,
      load_visibility_result(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, action) when action in [:analytics, :site_analytics] do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :analytics_summary,
      load_analytics_summary(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
    |> assign(:gsc_properties, load_gsc_properties(site_record_id(socket.assigns.site)))
  end

  defp assign_defaults(socket, action) when action in [:site_inspector, :site_site_inspector] do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :site_inspector_result,
      load_site_inspector_result(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, action) when action in [:brand_analysis, :site_brand_analysis] do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :brand_analysis_result,
      load_brand_analysis_result(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
    |> assign(
      :brand_analysis_runs,
      load_brand_analysis_runs(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, :team) do
    socket
    |> assign_defaults(:_default)
    |> assign(:team_members, load_team_members(socket.assigns.workspace_id))
    |> assign(:pending_team_invites, load_pending_team_invites(socket.assigns.workspace_id))
    |> assign(
      :seat_summary,
      AutopublishAi.Billing.Entitlements.team_seat_summary(socket.assigns.workspace_id)
    )
  end

  defp assign_defaults(socket, :settings) do
    socket
    |> assign_defaults(:_default)
    |> assign_workspace_settings_tab(socket.assigns[:settings_tab])
    |> assign(:workspace_settings, Map.get(socket.assigns.workspace, :settings) || %{})
  end

  defp assign_defaults(socket, action) when action in [:articles, :site_articles] do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :articles,
      load_dashboard_articles(
        socket.assigns.workspace_id,
        site_record_id(socket.assigns.site)
      )
    )
  end

  defp assign_defaults(socket, :integrations) do
    socket
    |> assign_defaults(:_default)
    |> assign_workspace_settings_tab("integrations")
    |> assign(:workspace_settings, Map.get(socket.assigns.workspace, :settings) || %{})
  end

  defp assign_defaults(socket, action) when action in [:article_detail, :site_article_detail] do
    article_id =
      socket.assigns.route_params["article_id"] || raise("article detail requires article_id")

    site = load_current_site(socket.assigns.workspace_id, socket.assigns.site_id)

    case Service.get_article(%{workspace_id: socket.assigns.workspace_id}, article_id) do
      {:ok, %{article: article, versions: versions, jobs: jobs}} ->
        article_site =
          site ||
            Repo.get_by(Site, id: article.site_id, workspace_id: socket.assigns.workspace_id)

        socket
        |> assign(:article, article)
        |> assign(:site, article_site)
        |> assign(:article_versions, versions)
        |> assign(:generation_jobs, jobs)
        |> assign(:article_editor_sync_status, "synced")

      {:error, reason} ->
        raise "failed to load article detail: #{inspect(reason)}"
    end
  end

  defp assign_defaults(socket, action) when action in [:new_article, :site_new_article] do
    params = normalize_keyword_research_params(socket.assigns.keyword_research_params)
    route_keyword = normalize_article_form_text(Map.get(socket.assigns.route_params, "keyword"))
    page_number = parse_positive_integer(Map.get(socket.assigns.route_params, "page"), 1)

    selected_keywords =
      socket.assigns[:article_selected_keywords]
      |> normalize_article_keywords()
      |> maybe_add_route_keyword(route_keyword)

    form_params =
      article_form_seed_params(
        socket.assigns.workspace,
        socket.assigns.route_params,
        selected_keywords
      )

    socket
    |> assign_defaults(:_default)
    |> assign(:article_selected_keywords, selected_keywords)
    |> assign(:article_keyword_page_number, page_number)
    |> assign(
      :article_keyword_results,
      load_keyword_results_page(
        site_record_id(socket.assigns.site),
        page_number,
        Map.get(params, "locale", "en-US")
      )
    )
    |> assign(
      :article_form,
      article_form(socket.assigns.workspace, selected_keywords, form_params)
    )
  end

  defp assign_defaults(socket, :site_domains) do
    socket
    |> assign_defaults(:site_detail)
    |> assign(:site_settings_tab, "domains")
  end

  defp assign_defaults(socket, :site_keyword_research) do
    params = normalize_keyword_research_params(socket.assigns.keyword_research_params)
    page_number = 1

    socket
    |> assign_defaults(:_default)
    |> assign(:keyword_research_form, keyword_research_form(params))
    |> assign(:keyword_research_params, params)
    |> assign(:keyword_page_number, page_number)
    |> assign(
      :keyword_results,
      load_keyword_results_page(
        site_record_id(socket.assigns.site),
        page_number,
        Map.get(params, "locale", "en-US")
      )
    )
  end

  defp assign_defaults(socket, :site_detail) do
    site_token = socket.assigns.site_id

    {site, theme_config, theme_slug} =
      if site_token do
        case Themes.get_site_with_theme(site_token) do
          {:ok, site} ->
            {site, site.theme["config"] || Themes.default_theme_config(),
             site.theme["theme_slug"] || "organic"}

          {:error, :not_found} ->
            raise("site not found: #{site_token}")

          other ->
            raise("unexpected site lookup result: #{inspect(other)}")
        end
      else
        {nil, Themes.default_theme_config(), "organic"}
      end

    custom_domains = load_custom_domains(site_record_id(site), socket.assigns[:workspace_id])

    domain_entitlement =
      case site do
        %Site{} = loaded_site ->
          AutopublishAi.Billing.Entitlements.domain_entitlement(
            socket.assigns[:workspace_id],
            loaded_site.id
          )

        nil ->
          %{}
      end

    socket
    |> assign_new(:site_settings_tab, fn -> "brand" end)
    |> assign(:site, site)
    |> assign(:domain_wizard_step, nil)
    |> assign(:domain_wizard_form, domain_wizard_form())
    |> assign(:domain_wizard_result, nil)
    |> assign(:site_settings_form, site_settings_form_for_site(site))
    |> assign(:theme_config, theme_config)
    |> assign(:theme_slug, theme_slug)
    |> assign(
      :theme_config_form,
      theme_config_form(theme_config_form_data(theme_config, theme_slug), theme_slug)
    )
    |> assign(:custom_domains, custom_domains)
    |> assign(:domain_entitlement, domain_entitlement)
  end

  defp assign_defaults(socket, :micro_tools) do
    socket
    |> assign_new(:tool_filter, fn -> "all" end)
    |> assign_new(:theme_config, fn -> Themes.default_theme_config() end)
    |> assign_new(:theme_slug, fn -> "organic" end)
  end

  defp assign_defaults(socket, :youtube_to_blog) do
    socket
    |> assign_defaults(:_default)
    |> assign(:youtube_article_page_number, 1)
    |> assign(:youtube_articles, load_youtube_articles(site_record_id(socket.assigns.site), 1))
    |> assign(
      :youtube_article_next_page,
      youtube_articles_next_page(site_record_id(socket.assigns.site), 1)
    )
  end

  defp assign_defaults(socket, :site_youtube_to_blog) do
    socket
    |> assign_defaults(:_default)
    |> assign(:youtube_article_page_number, 1)
    |> assign(:youtube_articles, load_youtube_articles(site_record_id(socket.assigns.site), 1))
    |> assign(
      :youtube_article_next_page,
      youtube_articles_next_page(site_record_id(socket.assigns.site), 1)
    )
  end

  defp assign_defaults(socket, :auto_blogging) do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :content_schedules,
      load_content_schedules(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, :site_auto_blogging) do
    socket
    |> assign_defaults(:_default)
    |> assign(
      :content_schedules,
      load_content_schedules(socket.assigns.workspace_id, site_record_id(socket.assigns.site))
    )
  end

  defp assign_defaults(socket, :bulk_generate) do
    socket
    |> assign_defaults(:_default)
    |> assign(:bulk_generate_modal, nil)
    |> assign(:bulk_keywords_form, bulk_batch_keywords_form())
    |> assign(:bulk_keywords_selected, [])
    |> assign(:bulk_keyword_pool, load_bulk_keyword_pool(site_record_id(socket.assigns.site)))
    |> assign(:bulk_youtube_form, bulk_batch_youtube_form())
    |> assign(:bulk_generation_result, nil)
  end

  defp assign_defaults(socket, :site_bulk_generate) do
    socket
    |> assign_defaults(:_default)
    |> assign(:bulk_generate_modal, nil)
    |> assign(:bulk_keywords_form, bulk_batch_keywords_form())
    |> assign(:bulk_keywords_selected, [])
    |> assign(:bulk_keyword_pool, load_bulk_keyword_pool(site_record_id(socket.assigns.site)))
    |> assign(:bulk_youtube_form, bulk_batch_youtube_form())
    |> assign(:bulk_generation_result, nil)
  end

  defp assign_defaults(socket, _action) do
    socket
    |> assign_new(:billing_period, fn -> "monthly" end)
    |> assign_new(:settings_tab, fn -> default_workspace_settings_tab() end)
    |> assign_new(:site_settings_tab, fn -> "brand" end)
    |> assign_new(:tool_filter, fn -> "all" end)
    |> assign(:team_invite_open, false)
    |> assign(:team_invite_form, team_invite_form())
    |> assign(:keyword_results, nil)
    |> assign(:keyword_results_loading, false)
    |> assign(:keyword_page_number, 1)
    |> assign(:article_keyword_results, [])
    |> assign(:article_keyword_page_number, 1)
    |> assign(:article_selected_keywords, [])
    |> assign(:tool_result, nil)
    |> assign(:site_inspector_result, nil)
    |> assign(:visibility_result, nil)
    |> assign(:gsc_properties, [])
    |> assign(:overview_counts, nil)
    |> assign(:team_members, [])
    |> assign(:pending_team_invites, [])
    |> assign(:gsc_connect_open, false)
    |> assign(:gsc_connect_step, nil)
    |> assign(:gsc_connect_form, gsc_connect_form())
    |> assign(:create_site_form, create_site_form())
    |> assign(
      :workspace_settings_form,
      workspace_settings_form(
        socket.assigns.workspace,
        socket.assigns[:settings_tab] || default_workspace_settings_tab()
      )
    )
    |> assign(:keyword_research_form, keyword_research_form())
    |> assign(:keyword_research_params, normalize_keyword_research_params(%{}))
    |> assign(
      :article_form,
      article_form(socket.assigns.workspace, socket.assigns[:article_selected_keywords] || [])
    )
    |> assign(:article_editor_sync_status, "synced")
    |> assign(:youtube_form, youtube_form())
    |> assign(:youtube_article_page_number, 1)
    |> assign(:youtube_article_next_page, nil)
    |> assign(:integration_form, integration_form())
    |> assign(:bulk_generate_modal, nil)
    |> assign(:bulk_keywords_form, bulk_keywords_form())
    |> assign(:bulk_keywords_selected, [])
    |> assign(:bulk_keyword_pool, [])
    |> assign(:bulk_youtube_form, bulk_youtube_form())
    |> assign_new(:theme_config, fn -> Themes.default_theme_config() end)
    |> assign_new(:theme_slug, fn -> "organic" end)
    |> assign_new(:keyword_tab, fn -> "related" end)
    |> assign_new(:keyword_country, fn -> "US" end)
    |> assign(:analytics_summary, nil)
  end

  @spec load_analytics_summary(String.t(), String.t() | nil) :: map() | nil
  defp load_analytics_summary(_workspace_id, nil), do: nil

  defp load_analytics_summary(workspace_id, site_id) when is_binary(site_id) do
    case Service.analytics_summary(%{workspace_id: workspace_id}, site_id, %{}) do
      {:ok, summary} -> summary
      {:error, reason} -> raise "failed to load analytics summary: #{inspect(reason)}"
    end
  end

  @spec load_brand_analysis_result(String.t(), String.t() | nil) :: map() | nil
  defp load_brand_analysis_result(_workspace_id, nil), do: nil

  defp load_brand_analysis_result(workspace_id, site_id) when is_binary(site_id) do
    case latest_brand_analysis_job(workspace_id, site_id) do
      nil -> nil
      job -> brand_analysis_result_from_job(job)
    end
  end

  @spec load_brand_analysis_runs(String.t(), String.t() | nil) :: [map()]
  defp load_brand_analysis_runs(_workspace_id, nil), do: []

  defp load_brand_analysis_runs(workspace_id, site_id) when is_binary(site_id) do
    from(job in GenerationJob,
      where:
        job.workspace_id == ^workspace_id and job.site_id == ^site_id and
          job.job_type == "brand_analysis" and job.status == "completed",
      order_by: [desc: job.inserted_at],
      limit: 5,
      select: %{
        inserted_at: job.inserted_at,
        completed_at: job.completed_at,
        output_json: job.output_json
      }
    )
    |> Repo.all()
    |> Enum.map(&brand_analysis_run_from_job/1)
  end

  @spec latest_brand_analysis_job(String.t(), String.t()) :: map() | nil
  defp latest_brand_analysis_job(workspace_id, site_id) do
    Repo.one(
      from(job in GenerationJob,
        where:
          job.workspace_id == ^workspace_id and job.site_id == ^site_id and
            job.job_type == "brand_analysis" and job.status == "completed",
        order_by: [desc: job.inserted_at],
        limit: 1,
        select: %{
          inserted_at: job.inserted_at,
          completed_at: job.completed_at,
          output_json: job.output_json
        }
      )
    )
  end

  @spec brand_analysis_result_from_job(map()) :: map()
  defp brand_analysis_result_from_job(%{
         output_json: output_json,
         inserted_at: inserted_at,
         completed_at: completed_at
       }) do
    Map.put(output_json || %{}, "saved_at", completed_at || inserted_at)
  end

  @spec brand_analysis_run_from_job(map()) :: map()
  defp brand_analysis_run_from_job(%{
         output_json: output_json,
         inserted_at: inserted_at,
         completed_at: completed_at
       }) do
    Map.put(output_json || %{}, "saved_at", completed_at || inserted_at)
  end

  @spec brand_analysis_history_series([map()]) :: [map()]
  defp brand_analysis_history_series(runs) do
    runs
    |> Enum.reverse()
    |> Enum.map(fn run ->
      %{
        date: run["saved_at"],
        clicks: Map.get(run, "article_count", 0)
      }
    end)
  end

  @spec brand_analysis_keyword_bar_width(non_neg_integer(), [map()]) :: non_neg_integer()
  defp brand_analysis_keyword_bar_width(_count, []), do: 0

  defp brand_analysis_keyword_bar_width(count, keywords) do
    max_count = keywords |> Enum.map(& &1["count"]) |> Enum.max(fn -> 1 end)
    round(count / max_count * 100)
  end

  @spec brand_analysis_display_keywords(map()) :: [map()]
  defp brand_analysis_display_keywords(%{} = brand_analysis_result) do
    recent_title_keys =
      brand_analysis_result
      |> Map.get("recent_titles", [])
      |> Enum.map(&brand_analysis_keyword_key/1)
      |> Enum.reject(&is_nil/1)
      |> MapSet.new()

    brand_analysis_result
    |> Map.get("top_keywords", [])
    |> List.wrap()
    |> Enum.reject(fn pillar ->
      case brand_analysis_keyword_key(Map.get(pillar, "keyword")) do
        nil -> true
        keyword_key -> MapSet.member?(recent_title_keys, keyword_key)
      end
    end)
  end

  defp brand_analysis_display_keywords(_brand_analysis_result), do: []

  @spec brand_analysis_pillar_empty_state_body(map()) :: String.t()
  defp brand_analysis_pillar_empty_state_body(%{} = brand_analysis_result) do
    article_count = Map.fetch!(brand_analysis_result, "article_count")

    if article_count > 0 do
      "The latest analysis reviewed #{article_count} articles but did not surface recurring keyword themes yet."
    else
      "No articles were available to analyze for recurring themes yet."
    end
  end

  @spec brand_analysis_pillar_mode_label(map() | nil) :: String.t()
  defp brand_analysis_pillar_mode_label(%{"scan_mode" => "combined_runs"}), do: "Combined runs"
  defp brand_analysis_pillar_mode_label(%{scan_mode: "combined_runs"}), do: "Combined runs"
  defp brand_analysis_pillar_mode_label(_brand_analysis_result), do: "Latest run"

  @spec brand_analysis_keyword_key(term()) :: String.t() | nil
  defp brand_analysis_keyword_key(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> String.downcase(trimmed)
    end
  end

  defp brand_analysis_keyword_key(_value), do: nil

  @spec format_brand_analysis_saved_at(DateTime.t() | nil) :: String.t()
  defp format_brand_analysis_saved_at(nil), do: "Unknown"

  defp format_brand_analysis_saved_at(%DateTime{} = datetime) do
    datetime
    |> DateTime.to_date()
    |> Date.to_string()
  end

  @spec load_visibility_result(String.t(), String.t() | nil) :: map() | nil
  defp load_visibility_result(_workspace_id, nil), do: nil

  defp load_visibility_result(workspace_id, site_id) when is_binary(site_id) do
    Cache.fetch_local(
      :live_view,
      {:visibility_result, workspace_id, site_id},
      :timer.minutes(2),
      fn ->
        project_query =
          from project in VisibilityProject,
            join: site in Site,
            on: site.id == project.site_id,
            where: project.site_id == ^site_id and site.workspace_id == ^workspace_id,
            order_by: [desc: project.inserted_at],
            limit: 1,
            select: project

        case Repo.one(project_query) do
          nil ->
            nil

          %VisibilityProject{} = project ->
            case Service.visibility_results(%{workspace_id: workspace_id}, project.id) do
              {:ok, result} -> result
              {:error, reason} -> raise "failed to load visibility results: #{inspect(reason)}"
            end
        end
      end
    )
  end

  @spec visibility_scan_error_message(term()) :: String.t()
  defp visibility_scan_error_message({:unverified_visibility_scan_provider, _provider}) do
    "Run a scan to see live citations."
  end

  defp visibility_scan_error_message(reason) do
    "Visibility scan failed: #{inspect(reason)}"
  end

  @spec gsc_connect_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp gsc_connect_form(params \\ %{}, action \\ nil) do
    GscConnectForm.form(params, action)
  end

  @spec gsc_connect_defaults(Site.t() | nil) :: map()
  defp gsc_connect_defaults(nil), do: %{}

  defp gsc_connect_defaults(%Site{} = site) do
    %{
      "site_domain" => gsc_site_domain(site),
      "blog_domain" => managed_blog_domain(site),
      "connect_site_domain" => true,
      "connect_blog_domain" => true
    }
  end

  @spec review_gsc_properties(Phoenix.HTML.Form.t()) :: [map()]
  defp review_gsc_properties(form) do
    form
    |> gsc_form_data()
    |> selected_gsc_properties()
  end

  @spec load_current_site(String.t(), String.t() | nil) :: Site.t() | nil
  defp load_current_site(_workspace_id, nil), do: nil

  defp load_current_site(workspace_id, site_slug) do
    Repo.get_by(Site, workspace_id: workspace_id, slug: site_slug)
  end

  @spec default_workspace_settings_tab() :: String.t()
  defp default_workspace_settings_tab, do: @default_workspace_settings_tab

  @spec normalize_workspace_settings_tab(String.t() | nil) :: String.t()
  defp normalize_workspace_settings_tab(tab) when tab in @workspace_settings_tab_values, do: tab

  defp normalize_workspace_settings_tab(_tab), do: @default_workspace_settings_tab

  @spec assign_workspace_settings_tab(Phoenix.LiveView.Socket.t(), String.t() | nil) ::
          Phoenix.LiveView.Socket.t()
  defp assign_workspace_settings_tab(socket, tab) do
    normalized_tab = normalize_workspace_settings_tab(tab)

    socket
    |> assign(:settings_tab, normalized_tab)
    |> assign(
      :workspace_settings_form,
      workspace_settings_form(socket.assigns[:workspace], normalized_tab)
    )
  end

  @spec selected_gsc_properties(map()) :: [map()]
  defp selected_gsc_properties(params) do
    [
      selected_gsc_property(params, "site_domain", "connect_site_domain"),
      selected_gsc_property(params, "blog_domain", "connect_blog_domain")
    ]
    |> Enum.reject(&is_nil/1)
  end

  @spec selected_gsc_property(map(), String.t(), String.t()) :: map() | nil
  defp selected_gsc_property(params, domain_key, flag_key) do
    if truthy_param?(Map.get(params, flag_key)) do
      case Map.get(params, domain_key) do
        value when is_binary(value) and value != "" ->
          domain = normalize_gsc_domain(value) || raise("invalid gsc domain #{inspect(value)}")

          %{
            label: gsc_property_label(domain_key),
            domain: domain,
            property_id: gsc_property_id(domain),
            display_name: "#{gsc_property_label(domain_key)} · #{domain}"
          }

        _ ->
          nil
      end
    else
      nil
    end
  end

  @spec truthy_param?(term()) :: boolean()
  defp truthy_param?(value), do: value in [true, "true", "on", "1", 1]

  @spec gsc_property_label(String.t()) :: String.t()
  defp gsc_property_label("site_domain"), do: "Primary site domain"
  defp gsc_property_label("blog_domain"), do: "Managed blog domain"

  @spec gsc_property_id(String.t()) :: String.t()
  defp gsc_property_id(domain), do: "sc-domain:#{domain}"

  @spec gsc_property_connected?([AnalyticsProperty.t()], String.t() | nil) :: boolean()
  defp gsc_property_connected?(_properties, nil), do: false

  defp gsc_property_connected?(properties, domain) do
    case normalize_gsc_domain(domain) do
      nil ->
        false

      normalized_domain ->
        Enum.any?(properties, &(&1.property_id == gsc_property_id(normalized_domain)))
    end
  end

  @spec gsc_form_data(Phoenix.HTML.Form.t()) :: map()
  defp gsc_form_data(form) do
    %{
      "site_domain" => gsc_form_field_value(form, :site_domain),
      "blog_domain" => gsc_form_field_value(form, :blog_domain),
      "connect_site_domain" =>
        if(Phoenix.HTML.Form.normalize_value("checkbox", form[:connect_site_domain].value),
          do: "true",
          else: "false"
        ),
      "connect_blog_domain" =>
        if(Phoenix.HTML.Form.normalize_value("checkbox", form[:connect_blog_domain].value),
          do: "true",
          else: "false"
        )
    }
  end

  @spec gsc_form_field_value(Phoenix.HTML.Form.t(), atom()) :: String.t()
  defp gsc_form_field_value(form, field) do
    case form[field].value do
      value when is_binary(value) -> value
      nil -> ""
      value -> to_string(value)
    end
  end

  @spec connect_gsc_properties(String.t(), String.t(), [map()]) :: :ok | {:error, term()}
  defp connect_gsc_properties(_workspace_id, _site_id, []), do: {:error, :no_properties_selected}

  defp connect_gsc_properties(workspace_id, site_id, properties) do
    Enum.reduce_while(properties, :ok, fn property, :ok ->
      params = %{
        "property_id" => Map.get(property, :property_id),
        "display_name" => Map.get(property, :display_name)
      }

      case Service.gsc_connect(%{workspace_id: workspace_id}, site_id, params) do
        {:ok, _analytics_property} -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  @spec gsc_connect_error_message(term()) :: String.t()
  defp gsc_connect_error_message(:no_properties_selected),
    do: "Select at least one Search Console property."

  defp gsc_connect_error_message(:gsc_refresh_token_missing),
    do: "Search Console is not set up yet."

  defp gsc_connect_error_message(:gsc_client_id_missing),
    do: "Search Console is not set up yet."

  defp gsc_connect_error_message(:gsc_client_secret_missing),
    do: "Search Console is not set up yet."

  defp gsc_connect_error_message(reason),
    do: "Failed to connect Search Console: #{inspect(reason)}"

  @spec load_overview_counts(String.t()) :: map()
  defp load_overview_counts(workspace_id) do
    %{
      published_articles:
        Repo.aggregate(
          from(article in Article,
            join: site in Site,
            on: site.id == article.site_id,
            where: site.workspace_id == ^workspace_id and article.status == "published"
          ),
          :count
        ),
      connected_sites:
        Repo.aggregate(
          from(site in Site,
            where: site.workspace_id == ^workspace_id
          ),
          :count
        ),
      saved_keywords:
        Repo.aggregate(
          from(row in KeywordResearchRow,
            join: site in Site,
            on: site.id == row.site_id,
            where: site.workspace_id == ^workspace_id
          ),
          :count
        ),
      connected_search_properties:
        Repo.aggregate(
          from(prop in AnalyticsProperty,
            join: site in Site,
            on: site.id == prop.site_id,
            where: site.workspace_id == ^workspace_id and prop.provider == "gsc"
          ),
          :count
        )
    }
  end

  @spec load_team_members(String.t()) :: [map()]
  defp load_team_members(workspace_id) do
    Repo.all(
      from membership in WorkspaceMembership,
        join: user in User,
        on: user.id == membership.user_id,
        where: membership.workspace_id == ^workspace_id,
        order_by: [asc: membership.inserted_at],
        select: %{
          name: user.name,
          email: user.email,
          role: membership.role,
          status: "active",
          joined_at: membership.inserted_at
        }
    )
  end

  @spec refresh_team_surface_state(Phoenix.LiveView.Socket.t()) :: Phoenix.LiveView.Socket.t()
  defp refresh_team_surface_state(socket) do
    workspace_id = socket.assigns.workspace_id

    socket
    |> assign(:team_members, load_team_members(workspace_id))
    |> assign(:pending_team_invites, load_pending_team_invites(workspace_id))
    |> assign(
      :seat_summary,
      AutopublishAi.Billing.Entitlements.team_seat_summary(workspace_id)
    )
  end

  @spec load_pending_team_invites(String.t()) :: [map()]
  defp load_pending_team_invites(workspace_id) do
    Repo.all(
      from invite in TeamInvite,
        where: invite.workspace_id == ^workspace_id and is_nil(invite.accepted_at),
        order_by: [desc: invite.inserted_at],
        select: %{
          email: invite.email,
          role: invite.role,
          status: "pending",
          invited_at: invite.inserted_at
        }
    )
  end

  @spec analytics_summary_has_data?(map() | nil) :: boolean()
  defp analytics_summary_has_data?(%{series: series}) when is_list(series), do: Enum.any?(series)

  defp analytics_summary_has_data?(%{"series" => series}) when is_list(series),
    do: Enum.any?(series)

  defp analytics_summary_has_data?(_summary), do: false

  @spec load_site_inspector_result(String.t(), String.t() | nil) :: map() | nil
  defp load_site_inspector_result(_workspace_id, nil), do: nil

  defp load_site_inspector_result(workspace_id, site_id) do
    Cache.fetch_local(
      :live_view,
      {:site_inspector_result, workspace_id, site_id},
      :timer.minutes(2),
      fn ->
        case latest_site_inspector_job(workspace_id, site_id) do
          nil -> nil
          job -> site_inspector_result_from_job(job)
        end
      end
    )
  end

  @spec latest_site_inspector_job(String.t(), String.t()) :: map() | nil
  defp latest_site_inspector_job(workspace_id, site_id) do
    Repo.one(
      from(job in GenerationJob,
        where:
          job.workspace_id == ^workspace_id and job.site_id == ^site_id and
            job.job_type == "site_inspector" and job.status == "completed",
        order_by: [desc: job.inserted_at],
        limit: 1,
        select: %{
          inserted_at: job.inserted_at,
          completed_at: job.completed_at,
          output_json: job.output_json
        }
      )
    )
  end

  @spec site_inspector_result_from_job(map()) :: map()
  defp site_inspector_result_from_job(%{
         output_json: output_json,
         inserted_at: inserted_at,
         completed_at: completed_at
       }) do
    Map.put(output_json || %{}, "saved_at", completed_at || inserted_at)
  end

  @spec load_gsc_properties(String.t() | nil) :: [AnalyticsProperty.t()]
  defp load_gsc_properties(nil), do: []

  defp load_gsc_properties(site_id) do
    from(prop in AnalyticsProperty,
      where:
        prop.site_id == ^site_id and prop.provider == "gsc" and
          fragment("? ~ ?", prop.property_id, ^"^sc-domain:[A-Za-z0-9.-]+$"),
      order_by: [asc: prop.inserted_at]
    )
    |> Repo.all()
  end

  @spec gsc_site_domain(Site.t()) :: String.t()
  defp gsc_site_domain(%Site{} = site) do
    normalize_gsc_domain(site.primary_domain) || raise("site domain is missing a valid hostname")
  end

  @spec managed_blog_domain(Site.t()) :: String.t()
  defp managed_blog_domain(%Site{} = site) do
    slug = Map.get(site, :slug) || raise("site slug is missing for managed blog domain")
    "#{slug}.autopublishai.com"
  end

  @spec normalize_gsc_domain(String.t() | nil) :: String.t() | nil
  defp normalize_gsc_domain(nil), do: nil

  defp normalize_gsc_domain(value) when is_binary(value) do
    trimmed = String.trim(value)

    cond do
      trimmed == "" ->
        nil

      String.contains?(trimmed, "://") ->
        case URI.parse(trimmed) do
          %URI{host: host} when is_binary(host) and host != "" -> String.downcase(host)
          _ -> nil
        end

      true ->
        trimmed
        |> String.trim_trailing("/")
        |> String.split("/", parts: 2)
        |> List.first()
        |> String.downcase()
    end
  end

  defp normalize_gsc_domain(_value), do: nil

  @spec assign_page_title(Phoenix.LiveView.Socket.t()) :: Phoenix.LiveView.Socket.t()
  defp assign_page_title(socket) do
    title =
      case {socket.assigns.page, socket.assigns.site} do
        {:site_keyword_research, %Site{name: name}} -> "Keyword Research for #{name}"
        {page, _site} -> page_title(page)
      end

    description = page_description(socket.assigns.page, socket.assigns.site)
    current_url = Map.get(socket.assigns, :current_url) || AutopublishAiWeb.Endpoint.url()

    socket
    |> assign(:title, title)
    |> assign(:page_title, "#{title} · AutoPublish AI")
    |> assign(
      :meta,
      SEO.build_meta(socket.assigns, %{
        title: "#{title} · AutoPublish AI",
        description: description,
        current_url: current_url,
        robots: "noindex, nofollow",
        lang: Map.get(socket.assigns, :locale, Locale.default_locale())
      })
    )
  end

  @spec page_description(atom(), Site.t() | nil) :: String.t()
  defp page_description(:overview, _site),
    do: "Track research, drafting, publishing, and search visibility from one dashboard."

  defp page_description(:sites, _site),
    do: "Add and manage client sites, domains, and publishing connections."

  defp page_description(:new_site, _site),
    do: "Create a new managed site and start the publishing workflow."

  defp page_description(:site_detail, %Site{name: name}),
    do: "View performance, integrations, and publishing status for #{name}."

  defp page_description(:site_articles, %Site{name: name}),
    do: "Plan, draft, and publish articles for #{name}."

  defp page_description(:site_new_article, %Site{name: name}),
    do: "Create a new article draft for #{name}."

  defp page_description(:site_article_detail, %Site{name: name}),
    do: "Review article content, SEO, and publishing actions for #{name}."

  defp page_description(:site_bulk_generate, %Site{name: name}),
    do: "Generate multiple article drafts for #{name}."

  defp page_description(:site_youtube_to_blog, %Site{name: name}),
    do: "Turn YouTube source material into a blog post for #{name}."

  defp page_description(:site_auto_blogging, %Site{name: name}),
    do: "Automate the full blogging workflow for #{name}."

  defp page_description(:site_keyword_research, %Site{name: name}),
    do: "Find keyword opportunities and content angles for #{name}."

  defp page_description(:site_analytics, %Site{name: name}),
    do: "Review content performance and search metrics for #{name}."

  defp page_description(:site_brand_analysis, %Site{name: name}),
    do: "Analyze the brand surface and content signals for #{name}."

  defp page_description(:site_ai_visibility, %Site{name: name}),
    do: "Measure AI search visibility and ranking signals for #{name}."

  defp page_description(:site_integrations, %Site{name: name}),
    do: "Connect publishing integrations and CMS targets for #{name}."

  defp page_description(:site_domains, %Site{name: name}),
    do: "Connect custom domains and keep DNS, SSL, and publishing aligned for #{name}."

  defp page_description(:site_integration_detail, %Site{name: name}),
    do: "Configure a publishing integration for #{name}."

  defp page_description(:site_site_inspector, %Site{name: name}),
    do: "Inspect technical SEO issues and search readiness for #{name}."

  defp page_description(:site_micro_tools, %Site{name: name}),
    do: "Use content tools to support #{name}."

  defp page_description(:site_micro_tool_detail, %Site{name: name}),
    do: "Run a focused tool for #{name}."

  defp page_description(:keyword_research, _site),
    do: "Search for keyword opportunities across your portfolio."

  defp page_description(:articles, _site),
    do: "Manage articles, drafts, and publishing status across the workspace."

  defp page_description(:new_article, _site),
    do: "Create a new article draft in the workspace."

  defp page_description(:article_detail, _site),
    do: "Review article content, SEO, and publishing actions."

  defp page_description(:youtube_to_blog, _site),
    do: "Turn YouTube sources into draft blog posts."

  defp page_description(:auto_blogging, _site),
    do: "Automate keyword research, drafting, and publishing."

  defp page_description(:bulk_generate, _site),
    do: "Generate multiple article drafts in one pass."

  defp page_description(:ai_visibility, _site),
    do: "Measure AI search visibility and ranking signals."

  defp page_description(:analytics, _site),
    do: "Review content performance and search metrics."

  defp page_description(:site_inspector, _site),
    do: "Inspect technical SEO issues and search readiness."

  defp page_description(:brand_analysis, _site),
    do: "Analyze the brand surface and content signals."

  defp page_description(:micro_tools, _site),
    do: "Use content tools to support the workflow."

  defp page_description(:micro_tool_detail, _site),
    do: "Run a focused tool."

  defp page_description(:integrations, _site),
    do: "Connect publishing integrations and CMS targets."

  defp page_description(:integration_detail, _site),
    do: "Configure a publishing integration."

  defp page_description(:billing, _site),
    do: "Review subscription, usage, and plan limits."

  defp page_description(:team, _site),
    do: "Manage workspace members and invitations."

  defp page_description(:settings, _site),
    do: "Adjust workspace preferences and automation settings."

  defp page_description(_page, %Site{name: name}),
    do: "Manage the #{name} workspace inside AutoPublish AI."

  defp page_description(_page, _site),
    do: "Manage research, drafting, publishing, and search visibility in AutoPublish AI."

  @spec workspace_generation_model(Workspace.t(), map()) :: String.t()
  defp workspace_generation_model(workspace, settings) do
    %{workspace | settings: settings}
    |> ArticleGeneration.resolve_model()
  end

  @spec refresh_article_detail(Phoenix.LiveView.Socket.t(), Ecto.UUID.t()) ::
          Phoenix.LiveView.Socket.t()
  defp refresh_article_detail(socket, article_id) do
    case Service.get_article(%{workspace_id: socket.assigns.workspace_id}, article_id) do
      {:ok, %{article: article, versions: versions, jobs: jobs}} ->
        socket
        |> assign(:article, article)
        |> assign(:article_versions, versions)
        |> assign(:generation_jobs, jobs)

      {:error, reason} ->
        raise "failed to refresh article detail: #{inspect(reason)}"
    end
  end

  @spec load_dashboard_articles(String.t(), String.t() | nil, map()) :: list(Article.t())
  defp load_dashboard_articles(workspace_id, site_id, params \\ %{}) do
    params =
      params
      |> Map.new()
      |> then(fn current_params ->
        if is_binary(site_id) do
          Map.put(current_params, "site_id", site_id)
        else
          current_params
        end
      end)

    case Service.list_articles(%{workspace_id: workspace_id}, params) do
      {:ok, %{articles: articles}} ->
        Enum.map(articles, fn article ->
          Map.put(article, :site_slug, site_route_token_for_article_site(article.site_id))
        end)

      {:error, reason} ->
        raise "failed to load articles: #{inspect(reason)}"
    end
  end

  @spec load_content_schedules(String.t(), String.t() | nil) :: [map()]
  defp load_content_schedules(_workspace_id, nil), do: []

  defp load_content_schedules(workspace_id, site_id) when is_binary(site_id) do
    case Service.list_schedules(%{workspace_id: workspace_id}, %{"site_id" => site_id}) do
      {:ok, %{schedules: schedules}} -> schedules
      {:error, reason} -> raise "failed to load content schedules: #{inspect(reason)}"
    end
  end

  @spec refresh_content_schedules(Phoenix.LiveView.Socket.t(), Site.t()) ::
          Phoenix.LiveView.Socket.t()
  defp refresh_content_schedules(socket, %Site{} = site) do
    assign(
      socket,
      :content_schedules,
      load_content_schedules(socket.assigns.workspace_id, site.id)
    )
  end

  @spec content_schedule_source_label(map()) :: String.t()
  defp content_schedule_source_label(%{source_type: "keyword"}), do: "Keyword research"
  defp content_schedule_source_label(%{source_type: "youtube"}), do: "YouTube"

  defp content_schedule_source_label(%{source_type: source_type}) when is_binary(source_type) do
    source_type
    |> String.replace("_", " ")
    |> String.trim()
    |> String.capitalize()
  end

  defp content_schedule_source_label(%{} = schedule) do
    Map.get(schedule, :source_type, "Unknown")
    |> to_string()
    |> String.capitalize()
  end

  @spec content_schedule_details(map()) :: String.t()
  defp content_schedule_details(%{} = schedule) do
    source_type = Map.get(schedule, :source_type) || Map.get(schedule, "source_type")

    source_config_json =
      Map.get(schedule, :source_config_json) || Map.get(schedule, "source_config_json") || %{}

    case source_type do
      "keyword" ->
        keywords =
          source_config_json
          |> Map.get("keywords", Map.get(source_config_json, "keyword_pool", []))
          |> List.wrap()
          |> Enum.reject(&(&1 == ""))
          |> Enum.take(3)

        case keywords do
          [] -> "Uses the site keyword pool"
          _ -> "Keywords: #{Enum.join(keywords, ", ")}"
        end

      "youtube" ->
        "YouTube video import queue"

      other when is_binary(other) and other != "" ->
        "#{String.capitalize(other)} source"

      _ ->
        "Content schedule"
    end
  end

  @spec content_schedule_next_run(map()) :: String.t()
  defp content_schedule_next_run(%{} = schedule) do
    format_schedule_timestamp(Map.get(schedule, :next_run_at) || Map.get(schedule, "next_run_at"))
  end

  @spec content_schedule_status_label(map()) :: String.t()
  defp content_schedule_status_label(%{} = schedule) do
    if Map.get(schedule, :enabled, Map.get(schedule, "enabled", false)) do
      "Enabled"
    else
      "Paused"
    end
  end

  @spec content_schedule_status_badge_class(map()) :: String.t()
  defp content_schedule_status_badge_class(%{} = schedule) do
    if Map.get(schedule, :enabled, Map.get(schedule, "enabled", false)) do
      "db-badge--success"
    else
      "db-badge--warning"
    end
  end

  @spec content_schedule_toggle_label(map()) :: String.t()
  defp content_schedule_toggle_label(%{} = schedule) do
    if Map.get(schedule, :enabled, Map.get(schedule, "enabled", false)) do
      "Pause"
    else
      "Enable"
    end
  end

  @spec content_schedule_toggle_loading_text(map()) :: String.t()
  defp content_schedule_toggle_loading_text(%{} = schedule) do
    if Map.get(schedule, :enabled, Map.get(schedule, "enabled", false)) do
      "Pausing..."
    else
      "Enabling..."
    end
  end

  @spec format_schedule_timestamp(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_schedule_timestamp(nil), do: "-"

  defp format_schedule_timestamp(%DateTime{} = timestamp) do
    timestamp |> DateTime.to_date() |> Date.to_iso8601()
  end

  defp format_schedule_timestamp(%NaiveDateTime{} = timestamp) do
    timestamp |> NaiveDateTime.to_date() |> Date.to_iso8601()
  end

  @spec format_bulk_credits(number()) :: String.t()
  defp format_bulk_credits(credits) when is_integer(credits), do: Integer.to_string(credits)

  defp format_bulk_credits(credits) when is_float(credits) do
    if credits == trunc(credits) do
      Integer.to_string(trunc(credits))
    else
      :erlang.float_to_binary(credits, decimals: 1)
    end
  end

  defp format_bulk_credits(credits), do: to_string(credits)

  @spec load_youtube_articles(String.t() | nil, pos_integer()) :: list(map())
  defp load_youtube_articles(nil, _page_number), do: []

  defp load_youtube_articles(site_id, page_number) do
    offset = max(page_number - 1, 0) * @youtube_articles_page_size

    Article
    |> join(:inner, [article], source in YouTubeSource,
      on: source.id == article.youtube_source_id
    )
    |> join(:inner, [article, _source], site in Site, on: site.id == article.site_id)
    |> where([article, _source], article.site_id == ^site_id and article.source_type == "youtube")
    |> order_by([article, _source], desc: article.inserted_at)
    |> limit(^@youtube_articles_page_size)
    |> offset(^offset)
    |> select([article, source, site], %{
      id: article.id,
      site_id: article.site_id,
      site_slug: site.slug,
      title: article.title,
      status: article.status,
      channel_name: source.channel_name,
      source_url: source.url
    })
    |> Repo.all()
  end

  @spec youtube_articles_next_page(String.t() | nil, pos_integer()) :: pos_integer() | nil
  defp youtube_articles_next_page(nil, _page_number), do: nil

  defp youtube_articles_next_page(site_id, page_number) do
    total_count =
      Article
      |> join(:inner, [article], source in YouTubeSource,
        on: source.id == article.youtube_source_id
      )
      |> where(
        [article, _source],
        article.site_id == ^site_id and article.source_type == "youtube"
      )
      |> Repo.aggregate(:count, :id)

    if page_number * @youtube_articles_page_size < total_count do
      page_number + 1
    else
      nil
    end
  end

  @spec load_bulk_keyword_pool(String.t() | nil) :: [String.t()]
  defp load_bulk_keyword_pool(nil), do: []

  defp load_bulk_keyword_pool(site_id) do
    from(row in KeywordResearchRow,
      where: row.site_id == ^site_id,
      order_by: [desc: row.priority_score, asc: row.keyword],
      limit: 50,
      select: row.keyword
    )
    |> Repo.all()
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  @spec bulk_keywords_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp bulk_keywords_form(params \\ %{}, action \\ nil) do
    BulkGenerateKeywordsForm.form(params, action)
  end

  @spec bulk_youtube_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp bulk_youtube_form(params \\ %{}, action \\ nil) do
    BulkGenerateYoutubeForm.form(params, action)
  end

  @spec bulk_batch_keywords_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp bulk_batch_keywords_form(params \\ %{}, action \\ nil) do
    BulkGenerateBatchKeywordsForm.form(params, action)
  end

  @spec bulk_batch_youtube_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp bulk_batch_youtube_form(params \\ %{}, action \\ nil) do
    BulkGenerateBatchYoutubeForm.form(params, action)
  end

  @spec bulk_keywords_mode(Phoenix.HTML.Form.t() | nil) :: String.t()
  defp bulk_keywords_mode(nil), do: "chips"

  defp bulk_keywords_mode(form) do
    Phoenix.HTML.Form.normalize_value("text", form[:selection_mode].value) || "chips"
  end

  @spec bulk_batch_keywords_params(Phoenix.HTML.Form.t(), [String.t()], String.t() | nil) :: map()
  defp bulk_batch_keywords_params(form, selected_keywords, mode \\ nil) do
    %{
      "selection_mode" => mode || bulk_keywords_mode(form),
      "keywords_csv" => Enum.join(selected_keywords, ", "),
      "article_count" => gsc_form_field_value(form, :article_count),
      "target_word_count" => gsc_form_field_value(form, :target_word_count),
      "generation_model" => gsc_form_field_value(form, :generation_model),
      "images_per_article" => gsc_form_field_value(form, :images_per_article),
      "visual_source" => gsc_form_field_value(form, :visual_source),
      "country" => gsc_form_field_value(form, :country),
      "locale" => gsc_form_field_value(form, :locale)
    }
  end

  @spec bulk_keywords_from_params(map()) :: [String.t()]
  defp bulk_keywords_from_params(params) do
    params
    |> Map.get("keywords_csv")
    |> parse_bulk_keywords()
  end

  @spec parse_bulk_keywords(String.t() | nil) :: [String.t()]
  defp parse_bulk_keywords(nil), do: []

  defp parse_bulk_keywords(value) when is_binary(value) do
    value
    |> String.split(~r/[\r\n,]+/, trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp parse_bulk_keywords(_value), do: []

  @spec toggle_bulk_keyword_selection([String.t()], String.t()) :: [String.t()]
  defp toggle_bulk_keyword_selection(selected_keywords, keyword) do
    keyword = String.trim(keyword)

    if keyword in selected_keywords do
      Enum.reject(selected_keywords, &(&1 == keyword))
    else
      selected_keywords ++ [keyword]
    end
    |> Enum.uniq()
  end

  @spec bulk_schedule_cadence(map()) :: String.t()
  defp bulk_schedule_cadence(params) do
    case Map.get(params, "cadence") || "now" do
      "now" -> "daily"
      cadence -> cadence
    end
  end

  @spec bulk_youtube_urls(map()) :: [String.t()]
  defp bulk_youtube_urls(params) do
    params
    |> Map.get("urls")
    |> normalize_bulk_youtube_urls()
  end

  @spec normalize_bulk_youtube_urls(String.t() | [String.t()] | nil) :: [String.t()]
  defp normalize_bulk_youtube_urls(nil), do: []

  defp normalize_bulk_youtube_urls(urls) when is_binary(urls) do
    urls
    |> String.split(~r/[\s,]+/, trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_bulk_youtube_urls(urls) when is_list(urls) do
    urls
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_bulk_youtube_urls(_urls), do: []

  @spec refresh_domain_surface_state(Phoenix.LiveView.Socket.t()) ::
          Phoenix.LiveView.Socket.t()
  defp refresh_domain_surface_state(socket) do
    site = socket.assigns.site
    site_id = site_record_id(site)
    workspace_id = socket.assigns.workspace_id

    socket
    |> assign(:custom_domains, load_custom_domains(site_id, workspace_id))
    |> assign(
      :domain_entitlement,
      case site do
        %Site{} = loaded_site ->
          AutopublishAi.Billing.Entitlements.domain_entitlement(workspace_id, loaded_site.id)

        _ ->
          %{}
      end
    )
  end

  @spec load_custom_domains(String.t() | nil, String.t() | nil) :: list()
  defp load_custom_domains(nil, _tenant), do: []

  defp load_custom_domains(site_id, tenant) do
    Phoenix.PubSub.subscribe(AutopublishAi.PubSub, "site_domains:#{site_id}")

    query =
      Ash.Query.for_read(AutopublishAi.Content.Resources.CustomDomain, :for_site, %{
        site_id: site_id
      })

    case Ash.read(query, tenant: tenant) do
      {:ok, domains} ->
        domains

      {:error, reason} ->
        raise "failed to load custom domains for site #{site_id}: #{inspect(reason)}"
    end
  end

  @spec create_site_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp create_site_form(params \\ %{}, action \\ nil) do
    CreateSiteForm.form(params, action)
  end

  @spec create_site_form_with_error(map(), atom(), String.t()) :: Phoenix.HTML.Form.t()
  defp create_site_form_with_error(params, field, message) when is_map(params) do
    %CreateSiteForm{}
    |> CreateSiteForm.changeset(params)
    |> Ecto.Changeset.add_error(field, message)
    |> Phoenix.Component.to_form(as: :create_site)
  end

  @spec site_settings_form_for_site(Site.t() | nil) :: Phoenix.HTML.Form.t()
  defp site_settings_form_for_site(nil) do
    SiteSettingsForm.form(site_settings_form_data(nil))
  end

  defp site_settings_form_for_site(%Site{} = site) do
    SiteSettingsForm.form(site_settings_form_data(site))
  end

  @spec site_settings_form_change(Site.t() | nil, map(), term()) :: Phoenix.HTML.Form.t()
  defp site_settings_form_change(site, params, action) when is_map(params) do
    site
    |> site_settings_form_data()
    |> Map.merge(params)
    |> SiteSettingsForm.form(action)
  end

  @spec site_settings_form_with_error(map(), atom(), String.t()) :: Phoenix.HTML.Form.t()
  defp site_settings_form_with_error(params, field, message) when is_map(params) do
    %SiteSettingsForm{}
    |> SiteSettingsForm.changeset(params)
    |> Ecto.Changeset.add_error(field, message)
    |> Phoenix.Component.to_form(as: :site_settings)
  end

  @spec brand_regeneration_required?(Site.t() | nil, String.t() | nil) :: boolean()
  defp brand_regeneration_required?(nil, _website_url), do: false

  defp brand_regeneration_required?(%Site{} = site, website_url) do
    current_url = normalize_website_url(website_url)

    source_url =
      normalize_website_url(Map.get(site, :brand_source_url) || Map.get(site, :landing_page_url))

    valid_website_url?(current_url) and current_url != source_url
  end

  @spec normalize_website_url(String.t() | nil) :: String.t() | nil
  defp normalize_website_url(nil), do: nil

  defp normalize_website_url(value) when is_binary(value) do
    value
    |> String.trim()
    |> String.trim_trailing("/")
  end

  defp normalize_website_url(value), do: value

  @spec site_onboarding_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp site_onboarding_form(params \\ %{}, action \\ nil) do
    SiteOnboardingForm.form(params, action)
  end

  @spec theme_config_form(map(), String.t(), term()) :: Phoenix.HTML.Form.t()
  defp theme_config_form(params, theme_slug, action \\ nil) do
    params
    |> Map.merge(theme_config_form_data(Themes.default_theme_config(), theme_slug), fn _key,
                                                                                       current,
                                                                                       _default ->
      current
    end)
    |> Map.put("theme_slug", theme_slug)
    |> ThemeConfigForm.form(action)
  end

  @spec keyword_research_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp keyword_research_form(params \\ %{}, action \\ nil) do
    params
    |> normalize_keyword_research_params()
    |> KeywordResearchForm.form(action)
  end

  @spec normalize_keyword_research_params(map()) :: map()
  defp normalize_keyword_research_params(params) do
    params
    |> Map.merge(%{"locale" => "en-US"}, fn _key, current, _default -> current end)
    |> Map.take(["locale"])
  end

  @spec begin_keyword_research(Phoenix.LiveView.Socket.t(), map(), pos_integer()) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  defp begin_keyword_research(socket, params, page_number) do
    normalized_params =
      params
      |> normalize_keyword_research_params()
      |> Map.put("page", page_number)

    workspace_id = socket.assigns.workspace_id

    site_id =
      site_record_id(socket.assigns.site) || Map.get(normalized_params, "site_id") ||
        raise("keyword research requires site_id")

    {:noreply,
     socket
     |> assign(:keyword_research_form, keyword_research_form(normalized_params))
     |> assign(:keyword_research_params, Map.delete(normalized_params, "page"))
     |> assign(:keyword_page_number, page_number)
     |> assign(:keyword_results_loading, true)
     |> start_async(:keyword_research_page, fn ->
       Service.keyword_research(
         %{workspace_id: workspace_id},
         Map.put(normalized_params, "site_id", site_id)
       )
     end)}
  end

  @spec maybe_start_keyword_research(Phoenix.LiveView.Socket.t()) :: Phoenix.LiveView.Socket.t()
  defp maybe_start_keyword_research(socket) do
    cond do
      socket.assigns.page != :site_keyword_research ->
        socket

      not site_onboarding_required?(socket.assigns.site) and
          Enum.empty?(socket.assigns.keyword_results || []) ->
        {:noreply, started_socket} =
          begin_keyword_research(
            socket,
            socket.assigns.keyword_research_params || %{},
            socket.assigns.keyword_page_number || 1
          )

        started_socket

      true ->
        socket
    end
  end

  @spec load_keyword_results_page(String.t() | nil, pos_integer(), String.t()) :: [
          KeywordResearchRow.t()
        ]
  defp load_keyword_results_page(nil, _page_number, _locale), do: []

  defp load_keyword_results_page(site_id, page_number, locale) do
    from(row in KeywordResearchRow,
      where:
        row.site_id == ^site_id and row.page_number == ^page_number and row.locale == ^locale,
      order_by: [desc: row.priority_score, asc: row.keyword]
    )
    |> Repo.all()
  end

  @spec site_onboarding_required?(Site.t() | map() | nil) :: boolean()
  defp site_onboarding_required?(nil), do: false

  defp site_onboarding_required?(%{onboarding_status: "completed"}),
    do: false

  defp site_onboarding_required?(%{onboarding_status: _status}), do: true

  @spec site_onboarding_error_message(term()) :: String.t()
  defp site_onboarding_error_message(:missing_landing_page_url),
    do: "Enter the site landing page URL before scraping."

  defp site_onboarding_error_message(:landing_page_empty),
    do: "The page needs more readable content."

  defp site_onboarding_error_message(:missing_gemini_api_key),
    do: "Connect Gemini to continue."

  defp site_onboarding_error_message(reason),
    do: "Page check failed: #{inspect(reason)}"

  @spec keyword_research_error_message(term()) :: String.t()
  defp keyword_research_error_message(:site_onboarding_required),
    do: "Connect the site page first."

  defp keyword_research_error_message(:site_brand_document_missing),
    do: "Connect the site page first."

  defp keyword_research_error_message(:missing_openrouter_api_key),
    do: "Connect OpenRouter to continue."

  defp keyword_research_error_message(:brand_keyword_request_failed),
    do: "Keyword research failed: OpenRouter rejected the request."

  defp keyword_research_error_message({:brand_keyword_http_error, 402, body}) do
    case brand_keyword_provider_message(body) do
      message when is_binary(message) ->
        if brand_keyword_credit_error?(message) do
          "Keyword research failed: OpenRouter credits are exhausted."
        else
          "Keyword research failed: OpenRouter returned HTTP 402. #{message}."
        end

      _ ->
        "Keyword research failed: OpenRouter returned HTTP 402."
    end
  end

  defp keyword_research_error_message({:brand_keyword_http_error, status, body}) do
    case brand_keyword_provider_message(body) do
      message when is_binary(message) ->
        "Keyword research failed: OpenRouter returned HTTP #{status}. #{message}."

      _ ->
        "Keyword research failed: OpenRouter returned HTTP #{status}."
    end
  end

  defp keyword_research_error_message(reason), do: "Keyword research failed: #{inspect(reason)}"

  @spec brand_keyword_provider_message(term()) :: String.t() | nil
  defp brand_keyword_provider_message(%{"error" => %{"message" => message}}),
    do: normalize_provider_message(message)

  defp brand_keyword_provider_message(%{"message" => message}),
    do: normalize_provider_message(message)

  defp brand_keyword_provider_message(message) when is_binary(message),
    do: normalize_provider_message(message)

  defp brand_keyword_provider_message(_body), do: nil

  @spec brand_keyword_credit_error?(String.t()) :: boolean()
  defp brand_keyword_credit_error?(message) do
    normalized_message = String.downcase(message)

    String.contains?(normalized_message, "insufficient credit") or
      String.contains?(normalized_message, "out of credits") or
      String.contains?(normalized_message, "credits are exhausted") or
      String.contains?(normalized_message, "credits exhausted") or
      String.contains?(normalized_message, "credits depleted")
  end

  @spec normalize_provider_message(term()) :: String.t() | nil
  defp normalize_provider_message(message) when is_binary(message) do
    case message |> String.trim() |> String.trim_trailing(".") do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_provider_message(_message), do: nil

  @spec article_form(Workspace.t() | nil, [String.t()]) :: Phoenix.HTML.Form.t()
  defp article_form(workspace, selected_keywords) do
    article_form(workspace, selected_keywords, %{}, nil)
  end

  @spec article_form(Workspace.t() | nil, [String.t()], map()) :: Phoenix.HTML.Form.t()
  defp article_form(workspace, selected_keywords, params) do
    article_form(workspace, selected_keywords, params, nil)
  end

  @spec article_form(Workspace.t() | nil, [String.t()], map(), term()) :: Phoenix.HTML.Form.t()
  defp article_form(workspace, selected_keywords, params, action) do
    defaults = %{
      "title" => "",
      "keywords_csv" => Enum.join(normalize_article_keywords(selected_keywords), ", "),
      "target_word_count" => 2000,
      "generation_model" => article_default_generation_model(workspace),
      "country" => ArticleLocalization.default_country(),
      "locale" => ArticleLocalization.default_locale()
    }

    params =
      defaults
      |> Map.merge(params, fn _key, default, current ->
        if current in [nil, ""], do: default, else: current
      end)
      |> Map.put("keywords_csv", Enum.join(normalize_article_keywords(selected_keywords), ", "))

    ArticleForm.form(params, action)
  end

  @spec article_default_generation_model(Workspace.t() | nil) :: String.t()
  defp article_default_generation_model(nil), do: ArticleGeneration.default_model()

  defp article_default_generation_model(workspace) do
    workspace_generation_model(workspace, Map.get(workspace, :settings) || %{})
  end

  @spec article_form_seed_params(Workspace.t(), map(), [String.t()]) :: map()
  defp article_form_seed_params(workspace, route_params, selected_keywords) do
    workspace_settings = Map.get(workspace, :settings) || %{}

    %{
      "title" => normalize_article_form_text(Map.get(route_params, "keyword")),
      "target_word_count" =>
        parse_positive_integer(Map.get(route_params, "target_word_count"), 2000),
      "generation_model" =>
        Map.get(route_params, "generation_model") || article_default_generation_model(workspace),
      "country" => Map.get(route_params, "country") || ArticleLocalization.default_country(),
      "locale" => Map.get(route_params, "locale") || ArticleLocalization.default_locale(),
      "visual_source" => workspace_visual_source(workspace_settings),
      "images_per_article" => workspace_images_per_article(workspace_settings),
      "keywords_csv" => Enum.join(normalize_article_keywords(selected_keywords), ", ")
    }
  end

  @spec article_form_params(Phoenix.HTML.Form.t() | nil) :: map()
  defp article_form_params(nil), do: %{}

  defp article_form_params(form) do
    %{
      "title" => article_form_value(form, :title),
      "keywords_csv" => article_form_value(form, :keywords_csv),
      "target_word_count" => article_form_value(form, :target_word_count),
      "generation_model" => article_form_value(form, :generation_model),
      "country" => article_form_value(form, :country),
      "locale" => article_form_value(form, :locale),
      "visual_source" => article_form_value(form, :visual_source),
      "images_per_article" => article_form_value(form, :images_per_article)
    }
  end

  @spec article_form_value(Phoenix.HTML.Form.t(), atom()) :: term()
  defp article_form_value(form, field) do
    form[field].value
  end

  @spec normalize_article_keywords([String.t()] | nil) :: [String.t()]
  defp normalize_article_keywords(keywords) when is_list(keywords) do
    keywords
    |> Enum.filter(&is_binary/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_article_keywords(_keywords), do: []

  @spec toggle_article_keyword([String.t()] | nil, String.t()) :: [String.t()]
  defp toggle_article_keyword(keywords, keyword) do
    keyword = normalize_article_form_text(keyword)

    keywords = normalize_article_keywords(keywords)

    cond do
      keyword == "" ->
        keywords

      keyword in keywords ->
        Enum.reject(keywords, &(&1 == keyword))

      true ->
        keywords ++ [keyword]
    end
  end

  @spec ensure_article_keyword_selected([String.t()] | nil, String.t()) :: [String.t()]
  defp ensure_article_keyword_selected(keywords, keyword) do
    keyword = normalize_article_form_text(keyword)

    normalized = normalize_article_keywords(keywords)

    cond do
      keyword == "" -> normalized
      keyword in normalized -> normalized
      true -> normalized ++ [keyword]
    end
  end

  @spec maybe_add_route_keyword([String.t()], String.t()) :: [String.t()]
  defp maybe_add_route_keyword(selected_keywords, ""), do: selected_keywords

  defp maybe_add_route_keyword(selected_keywords, route_keyword) do
    ensure_article_keyword_selected(selected_keywords, route_keyword)
  end

  @spec maybe_default_primary_keyword(map(), [String.t()]) :: map()
  defp maybe_default_primary_keyword(params, []), do: params

  defp maybe_default_primary_keyword(params, selected_keywords) do
    if normalize_article_form_text(Map.get(params, "title")) == "" do
      Map.put(params, "title", List.first(selected_keywords))
    else
      params
    end
  end

  @spec normalize_article_form_text(String.t() | nil) :: String.t()
  defp normalize_article_form_text(value) when is_binary(value), do: String.trim(value)

  defp normalize_article_form_text(_value), do: ""

  @spec article_editor_props(
          map(),
          [map()],
          String.t() | nil,
          map() | nil,
          Workspace.t(),
          map(),
          String.t()
        ) ::
          map()
  defp article_editor_props(
         article,
         article_versions,
         site_id,
         site,
         workspace,
         workspace_settings,
         generation_status
       ) do
    available_models = ArticleGeneration.available_models_for_plan(workspace.plan_key)
    all_models = ArticleGeneration.available_models()

    selected_model =
      Map.get(article, :generation_model) || Map.get(article, "generation_model") ||
        workspace_generation_model(workspace, workspace_settings)

    selected_country =
      Map.get(article, :country) || Map.get(article, "country") ||
        ArticleLocalization.default_country()

    selected_locale =
      Map.get(article, :locale) || Map.get(article, "locale") ||
        ArticleLocalization.default_locale()

    selected_visual_source = article_visual_source(article, workspace_settings)
    selected_image_style = workspace_image_style(workspace_settings)
    selected_images_per_article = article_images_per_article(article, workspace_settings)
    site_title = if is_map(site), do: Map.get(site, :name) || Map.get(site, "name"), else: nil
    site_slug = if is_map(site), do: Map.get(site, :slug) || Map.get(site, "slug"), else: nil

    %{
      "article" => article_editor_payload(article),
      "expectedAiImageCount" => article_expected_ai_image_count(article),
      "generationStatus" => generation_status,
      "imageStyle" => selected_image_style,
      "visualSource" => selected_visual_source,
      "imagesPerArticle" => selected_images_per_article,
      "siteTitle" => site_title || workspace.name,
      "siteSlug" => site_slug || site_id,
      "siteId" => site_id,
      "allModels" => all_models,
      "availableModels" => available_models,
      "modelPlanLabels" =>
        Map.new(all_models, fn model -> {model, ArticleGeneration.model_plan_label(model)} end),
      "selectedModel" => selected_model,
      "selectedCountry" => selected_country,
      "selectedLocale" => selected_locale,
      "countryOptions" => ArticleLocalization.countries(),
      "localeOptions" => ArticleLocalization.locales(),
      "lastGeneratedState" => article_last_generated_state(article_versions),
      "canSelectModel" => length(available_models) > 1,
      "workspacePlanKey" => workspace.plan_key
    }
  end

  @spec article_generation_model(map(), Workspace.t(), map()) :: String.t()
  defp article_generation_model(article, workspace, params) do
    provider_model =
      Map.get(params, "provider_model") ||
        Map.get(params, "generation_model") ||
        Map.get(article, :generation_model) ||
        Map.get(article, "generation_model")

    ArticleGeneration.resolve_model(workspace, provider_model)
  end

  @spec maybe_start_article_auto_generate(Phoenix.LiveView.Socket.t(), String.t()) ::
          Phoenix.LiveView.Socket.t()
  defp maybe_start_article_auto_generate(socket, current_uri) do
    cond do
      socket.assigns.page not in [:article_detail, :site_article_detail] ->
        socket

      not article_auto_generate_requested?(socket.assigns.route_params || %{}) ->
        socket

      is_nil(Map.get(socket.assigns, :article)) ->
        socket

      true ->
        socket =
          socket
          |> assign(:auto_generate_next_uri, remove_query_param(current_uri, "auto_generate"))
          |> assign(:auto_generate_article_id, socket.assigns.article.id)

        send(self(), {:start_article_auto_generate, socket.assigns.article.id})

        socket
    end
  end

  @spec article_auto_generate_requested?(map()) :: boolean()
  defp article_auto_generate_requested?(params) do
    Map.get(params, "auto_generate") == "true"
  end

  @spec start_article_generation(Phoenix.LiveView.Socket.t(), String.t(), map()) ::
          Phoenix.LiveView.Socket.t()
  defp start_article_generation(socket, article_id, params) do
    generation_params =
      Map.put(
        params,
        "provider_model",
        article_generation_model(socket.assigns.article, socket.assigns.workspace, params)
      )

    workspace_id = socket.assigns.workspace_id

    socket
    |> assign(:generation_status, "generating")
    |> start_async(:generate_draft, fn ->
      case Service.run_article_generation(
             %{workspace_id: workspace_id},
             article_id,
             "generate_draft",
             generation_params
           ) do
        {:ok, %{article: updated_article}} ->
          {:ok, updated_article}

        {:error, reason} ->
          {:error, reason}
      end
    end)
  end

  @spec maybe_clear_auto_generate_query(Phoenix.LiveView.Socket.t()) ::
          Phoenix.LiveView.Socket.t()
  defp maybe_clear_auto_generate_query(socket) do
    case Map.get(socket.assigns, :auto_generate_next_uri) do
      nil ->
        socket

      next_uri ->
        socket
        |> assign(:auto_generate_next_uri, nil)
        |> push_patch(to: next_uri)
    end
  end

  @spec remove_query_param(String.t(), String.t()) :: String.t()
  defp remove_query_param(current_uri, key) do
    uri = URI.parse(current_uri)

    cleaned_query =
      uri.query
      |> Kernel.||("")
      |> URI.decode_query()
      |> Map.delete(key)
      |> case do
        %{} = query_params when map_size(query_params) == 0 -> nil
        query_params -> URI.encode_query(query_params)
      end

    %URI{path: uri.path || "", query: cleaned_query, fragment: nil}
    |> URI.to_string()
  end

  @spec complete_article_generation(Phoenix.LiveView.Socket.t(), map(), String.t()) ::
          {:noreply, Phoenix.LiveView.Socket.t()}
  defp complete_article_generation(socket, updated_article, flash_message) do
    {:noreply,
     socket
     |> assign(:article, updated_article)
     |> refresh_article_detail(updated_article.id)
     |> assign(:generation_status, nil)
     |> put_flash(:info, flash_message)
     |> maybe_clear_auto_generate_query()}
  end

  @spec article_editor_payload(map()) :: map()
  defp article_editor_payload(article) do
    %{
      "id" => Map.get(article, :id) || Map.get(article, "id"),
      "title" => Map.get(article, :title) || Map.get(article, "title"),
      "slug" => Map.get(article, :slug) || Map.get(article, "slug"),
      "keywords" => Map.get(article, :keywords) || Map.get(article, "keywords") || [],
      "target_word_count" =>
        Map.get(article, :target_word_count) || Map.get(article, "target_word_count") || 2000,
      "generation_model" =>
        Map.get(article, :generation_model) || Map.get(article, "generation_model"),
      "images_per_article" =>
        Map.get(article, :images_per_article) || Map.get(article, "images_per_article"),
      "visual_source" => Map.get(article, :visual_source) || Map.get(article, "visual_source"),
      "country" => Map.get(article, :country) || Map.get(article, "country"),
      "locale" => Map.get(article, :locale) || Map.get(article, "locale"),
      "content_html" => Map.get(article, :content_html) || Map.get(article, "content_html"),
      "content_markdown" =>
        Map.get(article, :content_markdown) || Map.get(article, "content_markdown"),
      "word_count" => Map.get(article, :word_count) || Map.get(article, "word_count")
    }
  end

  @spec article_last_generated_state([map()]) :: map() | nil
  defp article_last_generated_state(article_versions) do
    article_versions
    |> Enum.find(fn version ->
      version.provider not in [nil, "manual"] and
        Map.get(version.prompt_snapshot || %{}, "job_type") in [
          "generate_draft",
          "rewrite_article"
        ]
    end)
    |> case do
      nil ->
        nil

      version ->
        prompt_snapshot = version.prompt_snapshot || %{}
        primary_keyword = Map.get(prompt_snapshot, "primary_keyword")
        related_keywords = Map.get(prompt_snapshot, "related_keywords") || []

        %{
          "content_markdown" => version.content_markdown || "",
          "primary_keyword" => primary_keyword,
          "keywords" => normalize_article_keywords([primary_keyword | related_keywords]),
          "target_word_count" => Map.get(prompt_snapshot, "target_word_count") || 2000,
          "model" => version.provider_model || Map.get(prompt_snapshot, "model"),
          "country" => Map.get(prompt_snapshot, "article_country"),
          "locale" => Map.get(prompt_snapshot, "article_locale")
        }
    end
  end

  @spec article_content_html(map()) :: String.t()
  defp article_content_html(article) do
    Map.get(article, :content_html) || Map.get(article, "content_html") || ""
  end

  @spec article_content_markdown(map()) :: String.t()
  defp article_content_markdown(article) do
    Map.get(article, :content_markdown) || Map.get(article, "content_markdown") || ""
  end

  @spec article_publish_provider(map() | nil, String.t() | nil, String.t() | nil) :: String.t()
  defp article_publish_provider(%Site{} = site, _site_id, _workspace_id),
    do: Map.get(site, :cms_type) || "wordpress"

  defp article_publish_provider(%{} = site, _site_id, _workspace_id),
    do: Map.get(site, :cms_type) || Map.get(site, "cms_type") || "wordpress"

  defp article_publish_provider(nil, site_id, workspace_id)
       when is_binary(site_id) and is_binary(workspace_id) do
    case Repo.get_by(Site, workspace_id: workspace_id, slug: site_id) do
      %Site{} = site -> Map.get(site, :cms_type) || "wordpress"
      _ -> "wordpress"
    end
  end

  defp article_publish_provider(_site, _site_id, _workspace_id), do: "wordpress"

  @spec article_editor_sync_status_label(String.t() | nil) :: String.t()
  defp article_editor_sync_status_label("dirty"), do: "Needs save"
  defp article_editor_sync_status_label("syncing"), do: "Saving"
  defp article_editor_sync_status_label("synced"), do: "Saved"
  defp article_editor_sync_status_label("error"), do: "Save failed"
  defp article_editor_sync_status_label(_status), do: "Saved"

  @spec article_editor_sync_status_class(String.t() | nil) :: String.t()
  defp article_editor_sync_status_class("synced"), do: "db-status-pill--success"
  defp article_editor_sync_status_class("dirty"), do: "db-status-pill--warning"
  defp article_editor_sync_status_class("syncing"), do: "db-status-pill--warning"
  defp article_editor_sync_status_class("error"), do: "db-status-pill--warning"
  defp article_editor_sync_status_class(_status), do: "db-status-pill--neutral"

  @spec article_markdown_word_count(map()) :: non_neg_integer()
  defp article_markdown_word_count(article) do
    article_content_markdown(article)
    |> String.split(~r/\s+/, trim: true)
    |> length()
  end

  @spec article_expected_ai_image_count(map()) :: pos_integer()
  defp article_expected_ai_image_count(article) do
    parse_positive_integer(
      Map.get(article, :images_per_article) || Map.get(article, "images_per_article"),
      1
    )
  end

  @spec article_images_per_article(map(), map()) :: pos_integer()
  defp article_images_per_article(article, workspace_settings) do
    parse_positive_integer(
      Map.get(article, :images_per_article) ||
        Map.get(article, "images_per_article") ||
        Map.get(workspace_settings, "images_per_article"),
      1
    )
  end

  @spec article_visual_source(map(), map()) :: String.t()
  defp article_visual_source(article, workspace_settings) do
    Map.get(article, :visual_source) ||
      Map.get(article, "visual_source") ||
      Map.get(workspace_settings, "visual_source") ||
      "ai"
  end

  @spec workspace_image_style(map()) :: String.t()
  defp workspace_image_style(workspace_settings) do
    Map.get(workspace_settings, "image_style") || "Abstract / Editorial"
  end

  @spec workspace_visual_source(map()) :: String.t()
  defp workspace_visual_source(workspace_settings) do
    Map.get(workspace_settings, "visual_source") || "ai"
  end

  @spec workspace_images_per_article(map()) :: pos_integer()
  defp workspace_images_per_article(workspace_settings) do
    parse_positive_integer(Map.get(workspace_settings, "images_per_article"), 1)
  end

  @spec search_free_images(String.t(), String.t(), integer()) ::
          {:ok, list(map())} | {:error, term()}
  defp search_free_images("stock", query, limit) do
    providers = ["pexels", "pixabay"]

    results =
      providers
      |> Task.async_stream(
        fn provider ->
          {:ok, provider_results} = search_free_images(provider, query, limit)
          provider_results
        end,
        ordered: true,
        timeout: :infinity
      )
      |> Enum.flat_map(fn
        {:ok, provider_results} -> provider_results
        {:exit, reason} -> raise "failed to search stock images: #{inspect(reason)}"
      end)
      |> Enum.uniq_by(& &1.image_url)
      |> Enum.take(limit)

    {:ok, results}
  end

  defp search_free_images(provider, query, limit) do
    case Application.get_env(:autopublish_ai, :stock_image_search_provider) do
      nil ->
        search_free_images_http(provider, query, limit)

      provider_module when is_atom(provider_module) ->
        provider_module.search(provider, query, limit)
    end
  end

  defp search_free_images_http(provider, query, limit) do
    provider = normalize_image_provider(provider)
    query = normalize_search_query(query)

    url = stock_search_url(provider, query)
    response = Req.get!(url, headers: [{"user-agent", "Mozilla/5.0"}])

    results =
      response.body
      |> extract_stock_image_urls(provider)
      |> Enum.uniq()
      |> Enum.take(limit)
      |> Enum.with_index(1)
      |> Enum.map(fn {image_url, index} ->
        %{
          image_url: image_url,
          title: "#{String.capitalize(provider)} image #{index}: #{query}",
          provider: provider,
          source_url: url
        }
      end)

    {:ok, results}
  end

  @spec normalize_image_provider(String.t()) :: String.t()
  defp normalize_image_provider(provider) do
    provider = String.downcase(provider || "")

    case provider do
      "pexels" -> provider
      "pixabay" -> provider
      _ -> raise("unsupported image provider: #{inspect(provider)}")
    end
  end

  @spec normalize_search_query(String.t()) :: String.t()
  defp normalize_search_query(query) when is_binary(query) do
    query = String.trim(query)

    if query == "" do
      raise("image search query is required")
    else
      query
    end
  end

  @spec stock_search_url(String.t(), String.t()) :: String.t()
  defp stock_search_url("pexels", query) do
    "https://www.pexels.com/search/#{URI.encode_www_form(query)}/"
  end

  defp stock_search_url("pixabay", query) do
    "https://pixabay.com/images/search/#{URI.encode_www_form(query)}/"
  end

  @spec extract_stock_image_urls(String.t(), String.t()) :: [String.t()]
  defp extract_stock_image_urls(body, "pexels") do
    Regex.scan(~r|https://images\.pexels\.com/photos/[^"'<>\s]+|, body)
    |> List.flatten()
  end

  defp extract_stock_image_urls(body, "pixabay") do
    Regex.scan(~r|https://(?:cdn\.)?pixabay\.com/get/[^"'<>\s]+|, body)
    |> List.flatten()
  end

  @spec youtube_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp youtube_form(params \\ %{}, action \\ nil) do
    YouTubeImportForm.form(params, action)
  end

  @spec parse_positive_integer(term(), pos_integer()) :: pos_integer()
  defp parse_positive_integer(value, _default) when is_integer(value) and value > 0, do: value

  defp parse_positive_integer(value, default) when is_binary(value) do
    value
    |> String.to_integer()
    |> parse_positive_integer(default)
  end

  defp parse_positive_integer(nil, default), do: default

  defp parse_positive_integer(value, _default) when is_integer(value) and value <= 0 do
    raise("expected a positive integer, got #{inspect(value)}")
  end

  defp parse_positive_integer(value, _default) do
    raise("expected a positive integer, got #{inspect(value)}")
  end

  @spec integration_form(map(), term(), String.t() | nil) :: Phoenix.HTML.Form.t()
  defp integration_form(params, action, provider) do
    IntegrationForm.form(params, action, provider)
  end

  defp integration_form() do
    IntegrationForm.form(%{}, nil, nil)
  end

  @spec team_invite_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp team_invite_form(params \\ %{}, action \\ nil) do
    TeamInviteForm.form(params, action)
  end

  @spec domain_wizard_form(map(), term()) :: Phoenix.HTML.Form.t()
  defp domain_wizard_form(params \\ %{}, action \\ nil) do
    DomainWizardForm.form(params, action)
  end

  @spec workspace_settings_form(Workspace.t() | nil, String.t(), term()) :: Phoenix.HTML.Form.t()
  defp workspace_settings_form(_workspace_or_nil, tab, action \\ nil)

  defp workspace_settings_form(nil, tab, action) do
    WorkspaceSettingsForm.form(%{}, "free", tab, action)
  end

  defp workspace_settings_form(%Workspace{} = workspace, tab, action) do
    WorkspaceSettingsForm.form(
      Map.get(workspace, :settings) || %{},
      workspace.plan_key,
      tab,
      action
    )
  end

  @spec normalize_domain(term()) :: String.t()
  defp normalize_domain(domain) when is_binary(domain) do
    domain
    |> String.trim()
    |> String.replace_prefix("https://", "")
    |> String.replace_prefix("http://", "")
    |> String.trim_trailing("/")
  end

  defp normalize_domain(_domain), do: ""

  @spec site_record_id(Site.t() | nil) :: String.t() | nil
  defp site_record_id(nil), do: nil
  defp site_record_id(%Site{id: site_id}), do: site_id

  @spec site_route_token_for_article_site(String.t()) :: String.t()
  defp site_route_token_for_article_site(site_id) do
    case Repo.get(Site, site_id) do
      %Site{slug: slug} when is_binary(slug) and slug != "" -> slug
      nil -> raise("site not found for article route: #{site_id}")
      site -> raise("site slug is missing for article route: #{inspect(site)}")
    end
  end

  @spec site_settings_form_data(Site.t() | nil) :: map()
  defp site_settings_form_data(nil) do
    %{
      "name" => "",
      "slug" => "",
      "primary_domain" => "",
      "landing_page_url" => "",
      "brand_name" => "",
      "brand_overview" => "",
      "key_features" => "",
      "brand_voice" => "",
      "default_language" => "en",
      "cms_type" => "managed"
    }
  end

  defp site_settings_form_data(site) do
    brand_profile = site_brand_profile_data(site)

    base = %{
      "name" => Map.get(site, :name) || "",
      "slug" => Map.get(site, :slug) || "",
      "primary_domain" => Map.get(site, :primary_domain) || "",
      "landing_page_url" =>
        Map.get(site, :landing_page_url) ||
          Map.get(brand_profile || %{}, "brand_source_url") || "",
      "brand_name" => Map.get(site, :brand_name) || "",
      "brand_overview" => Map.get(site, :brand_overview) || "",
      "key_features" => Map.get(site, :key_features) || "",
      "brand_voice" => Map.get(site, :brand_voice) || "",
      "default_language" => Map.get(site, :default_language) || "en",
      "cms_type" => Map.get(site, :cms_type) || "managed"
    }

    case brand_profile do
      nil ->
        base

      profile ->
        Map.merge(base, profile, fn _key, current, derived ->
          if current == "", do: derived, else: current
        end)
    end
  end

  @spec site_brand_profile_data(Site.t() | nil) :: map() | nil
  defp site_brand_profile_data(nil), do: nil

  defp site_brand_profile_data(%Site{} = site) do
    case Service.latest_site_brand_profile(site.id) do
      {:ok, profile} -> Map.new(profile, fn {key, value} -> {Atom.to_string(key), value} end)
      {:error, :site_brand_document_missing} -> nil
      {:error, reason} -> raise "failed to load latest brand profile: #{inspect(reason)}"
    end
  end

  @spec valid_website_url?(String.t() | nil) :: boolean()
  defp valid_website_url?(value) when is_binary(value) do
    case URI.parse(String.trim(value)) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
        true

      _ ->
        false
    end
  end

  defp valid_website_url?(_value), do: false

  @spec theme_config_form_data(map(), String.t()) :: map()
  defp theme_config_form_data(config, theme_slug) do
    social_links = Map.get(config, "social_links", [])

    %{
      "theme_slug" => theme_slug,
      "site_title" => Map.get(config, "site_title", ""),
      "site_tagline" => Map.get(config, "site_tagline", ""),
      "hero_title" => Map.get(config, "hero_title", ""),
      "hero_subtitle" => Map.get(config, "hero_subtitle", ""),
      "subscribe_cta" => Map.get(config, "subscribe_cta", ""),
      "nav_links_csv" => nav_links_csv(Map.get(config, "nav_links", [])),
      "footer_tagline" => Map.get(config, "footer_tagline", ""),
      "instagram_href" => social_link_href(social_links, "Instagram"),
      "pinterest_href" => social_link_href(social_links, "Pinterest")
    }
  end

  @spec integration_submit_params(map(), String.t() | nil) :: map()
  defp integration_submit_params(params, provider) do
    credentials =
      case provider do
        "managed" -> %{}
        _ -> %{"token" => Map.get(params, "token", "")}
      end

    %{
      "credentials" => credentials,
      "base_url" => Map.get(params, "base_url", ""),
      "label" => Map.get(params, "label", ""),
      "default_status" => Map.get(params, "default_status", "draft")
    }
  end

  @spec nav_links_csv(list()) :: String.t()
  defp nav_links_csv(nav_links) do
    nav_links
    |> Enum.map(&Map.get(&1, "label", ""))
    |> Enum.reject(&(&1 == ""))
    |> Enum.join(", ")
  end

  @spec social_link_href(list(), String.t()) :: String.t()
  defp social_link_href(links, platform) do
    links
    |> Enum.find_value("", fn link ->
      if Map.get(link, "platform") == platform, do: Map.get(link, "href", ""), else: nil
    end)
  end

  @spec page_title(atom()) :: String.t()
  defp page_title(:overview), do: "Dashboard"
  defp page_title(:sites), do: "Sites"
  defp page_title(:new_site), do: "Add Site"
  defp page_title(:site_detail), do: "Site Settings"
  defp page_title(:keyword_research), do: "Keyword Research"
  defp page_title(:articles), do: "Articles"
  defp page_title(:new_article), do: "New Article"
  defp page_title(:article_detail), do: "Article Editor"
  defp page_title(:youtube_to_blog), do: "YouTube to Blog"
  defp page_title(:auto_blogging), do: "Auto Blogging"
  defp page_title(:ai_visibility), do: "AI Search Visibility"
  defp page_title(:analytics), do: "Analytics"
  defp page_title(:brand_analysis), do: "Brand Analysis"
  defp page_title(:site_inspector), do: "Site Inspector"
  defp page_title(:micro_tools), do: "Content Tools"
  defp page_title(:micro_tool_detail), do: "Tool"
  defp page_title(:integrations), do: "Integrations"
  defp page_title(:integration_detail), do: "Integration Setup"
  defp page_title(:billing), do: "Subscription"
  defp page_title(:team), do: "Team"
  defp page_title(:settings), do: "Settings"
  defp page_title(:bulk_generate), do: "Bulk Generate"
  defp page_title(:site_articles), do: "Articles"
  defp page_title(:site_new_article), do: "New Article"
  defp page_title(:site_article_detail), do: "Article Editor"
  defp page_title(:site_bulk_generate), do: "Bulk Generate"
  defp page_title(:site_youtube_to_blog), do: "YouTube to Blog"
  defp page_title(:site_auto_blogging), do: "Auto Blogging"
  defp page_title(:site_keyword_research), do: "Keyword Research"
  defp page_title(:site_analytics), do: "Analytics"
  defp page_title(:site_brand_analysis), do: "Brand Analysis"
  defp page_title(:site_ai_visibility), do: "AI Search Visibility"
  defp page_title(:site_site_inspector), do: "Site Inspector"
  defp page_title(:site_micro_tools), do: "Content Tools"
  defp page_title(:site_micro_tool_detail), do: "Tool"
  defp page_title(:site_integrations), do: "Integrations"
  defp page_title(:site_integration_detail), do: "Integration Setup"
  defp page_title(:site_domains), do: "Custom Domains"
end
