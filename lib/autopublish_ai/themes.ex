defmodule AutopublishAi.Themes do
  @moduledoc """
  Context for managed-blog theme data access.

  Uses Repo/Ecto directly (bypassing Ash multitenancy) so public routes and
  pre-auth dashboard pages can query theme configuration without a tenant context.
  """

  import Ecto.Query

  alias AutopublishAi.Cache
  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.ThemeHosting

  @available_themes [
    %{
      slug: "organic",
      name: "Organic",
      description: "Warm cream editorial blog — shared typography set",
      preview_color: "#3D5A45",
      tier: "free"
    },
    %{
      slug: "highway",
      name: "Highway",
      description: "Dark tech editorial blog — 3-column layout, orange accent",
      preview_color: "#F97316",
      tier: "free"
    },
    %{
      slug: "brute",
      name: "Brute",
      description: "Playful brutalist magazine — pill nav, bold cards, bright editorial blocks",
      preview_color: "#FF6074",
      tier: "free"
    },
    %{
      slug: "transact",
      name: "Transact",
      description: "Sleek dark magazine — featured carousel, clean serif hero, tag-heavy layout",
      preview_color: "#F4C430",
      tier: "free"
    }
  ]

  @default_theme_config %{
    "site_title" => "My Blog",
    "site_tagline" => "An editorial blog about living beautifully.",
    "hero_title" => "Stories worth reading, delivered weekly",
    "hero_subtitle" => "Curated lifestyle, travel, and culture directly to your inbox.",
    "subscribe_cta" => "Join Newsletter",
    "nav_links" => [
      %{"label" => "Lifestyle", "href" => "#"},
      %{"label" => "Food", "href" => "#"},
      %{"label" => "Travel", "href" => "#"},
      %{"label" => "Health", "href" => "#"}
    ],
    "footer_tagline" => "An editorial blog about living beautifully.",
    "footer_links" => [
      %{"label" => "Privacy", "href" => "#"},
      %{"label" => "Terms", "href" => "#"}
    ],
    "social_links" => [
      %{"platform" => "Instagram", "href" => ""},
      %{"platform" => "Pinterest", "href" => ""}
    ]
  }

  @spec available_themes() :: list(map())
  def available_themes, do: @available_themes

  @spec demo_site_cards() :: list(map())
  def demo_site_cards do
    Enum.map(@available_themes, fn theme ->
      demo_site = demo_site_for_theme_slug!(theme.slug)
      demo_config = demo_site.theme["config"]

      %{
        slug: theme.slug,
        name: theme.name,
        description: theme.description,
        tier: theme.tier,
        preview_color: theme.preview_color,
        demo_url: demo_preview_url(theme.slug, demo_site.slug),
        demo_site_name: demo_site.name,
        demo_domain: demo_site.primary_domain,
        demo_headline: demo_config["hero_title"],
        demo_summary: demo_config["hero_subtitle"]
      }
    end)
  end

  @spec default_theme_config() :: map()
  def default_theme_config, do: @default_theme_config

  @spec preview_theme_config(String.t(), String.t(), map()) :: map()
  def preview_theme_config(site_slug, theme_slug, config)
      when is_binary(site_slug) and is_binary(theme_slug) and is_map(config) do
    nav_links = Map.get(config, "nav_links", [])
    footer_links = Map.get(config, "footer_links", [])

    config
    |> Map.put("nav_links", normalize_preview_nav_links(nav_links, site_slug, theme_slug))
    |> Map.put("footer_links", normalize_preview_footer_links(footer_links))
  end

  @spec get_site_with_theme(binary()) :: {:ok, map()} | {:error, :not_found}
  def get_site_with_theme(site_slug) do
    Cache.fetch_layered(
      {:site_with_theme, site_slug},
      :timer.minutes(5),
      distributed_ttl_ms(),
      fn ->
        case demo_site(site_slug) do
          nil ->
            case Repo.get_by(Site, slug: site_slug) do
              nil ->
                {:error, :not_found}

              site ->
                hosting = Repo.get_by(ThemeHosting, site_id: site.id)
                theme_slug = (hosting && hosting.theme_slug) || "organic"
                config = merge_with_defaults(hosting)
                config = preview_theme_config(site.slug, theme_slug, config)

                theme = %{"theme_slug" => theme_slug, "config" => config}

                {:ok,
                 site
                 |> Map.put(:theme, theme)
                 |> normalize_site_theme()
                 |> Map.put(:theme_cache_version, theme_cache_version(site, hosting))}
            end

          demo_site ->
            {:ok, normalize_site_theme(demo_site)}
        end
      end
    )
  end

  @spec get_theme_hosting(binary()) :: ThemeHosting.t() | nil
  def get_theme_hosting(site_id) do
    Repo.get_by(ThemeHosting, site_id: site_id)
  end

  @spec upsert_theme_hosting(binary(), String.t(), map()) ::
          {:ok, ThemeHosting.t()} | {:error, Ecto.Changeset.t() | :site_not_found}
  def upsert_theme_hosting(site_id, theme_slug, config) do
    case Repo.get(Site, site_id) do
      nil ->
        {:error, :site_not_found}

      site ->
        merged_config = Map.merge(@default_theme_config, config)
        normalized_config = preview_theme_config(site.slug, theme_slug, merged_config)

        case Repo.get_by(ThemeHosting, site_id: site_id) do
          nil ->
            %ThemeHosting{}
            |> ThemeHosting.changeset(%{
              workspace_id: site.workspace_id,
              site_id: site.id,
              theme_slug: theme_slug,
              theme_config_json: normalized_config,
              plan_key: "free",
              theme_version: "1.0.0",
              page_quota: 50,
              storage_quota_mb: 100,
              enabled: true
            })
            |> Repo.insert()

          existing ->
            existing
            |> ThemeHosting.changeset(%{
              theme_slug: theme_slug,
              theme_config_json: normalized_config
            })
            |> Repo.update()
        end
        |> case do
          {:ok, hosting} ->
            :ok = Cache.invalidate({:site, site_id})
            :ok = Cache.invalidate({:site, site.slug})
            {:ok, hosting}

          {:error, reason} ->
            {:error, reason}
        end
    end
  end

  @spec list_published_articles(binary(), keyword()) :: list(Article.t())
  def list_published_articles(site_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, 6)

    Cache.fetch_layered(
      {:published_articles, site_id, limit},
      :timer.minutes(2),
      distributed_ttl_ms(),
      fn ->
        case demo_articles(site_id) do
          nil ->
            from(a in Article,
              where: a.site_id == ^site_id and a.status == "published",
              order_by: [desc: a.inserted_at],
              limit: ^limit
            )
            |> Repo.all()

          articles ->
            Enum.take(articles, limit)
        end
      end
    )
  end

  @spec list_sites_for_workspace(binary()) :: list(Site.t())
  def list_sites_for_workspace(workspace_id) do
    from(s in Site,
      where: s.workspace_id == ^workspace_id,
      order_by: [asc: s.inserted_at]
    )
    |> Repo.all()
  end

  @spec list_all_sites() :: list(Site.t())
  def list_all_sites do
    from(s in Site, order_by: [asc: s.inserted_at])
    |> Repo.all()
  end

  # ── Private ────────────────────────────────────────────────────────────────

  @spec merge_with_defaults(ThemeHosting.t() | nil) :: map()
  defp merge_with_defaults(nil), do: @default_theme_config

  defp merge_with_defaults(%{theme_config_json: config}) when map_size(config) > 0 do
    Map.merge(@default_theme_config, config)
  end

  defp merge_with_defaults(_), do: @default_theme_config

  @spec normalize_site_theme(map()) :: map()
  defp normalize_site_theme(
         %{slug: site_slug, theme: %{"theme_slug" => theme_slug, "config" => config}} = site
       ) do
    normalized_config = preview_theme_config(site_slug, theme_slug, config || %{})

    Map.update(site, :theme, %{}, fn theme -> Map.put(theme, "config", normalized_config) end)
  end

  defp normalize_site_theme(site), do: site

  @spec normalize_preview_nav_links(term(), String.t(), String.t()) :: [map()]
  defp normalize_preview_nav_links(nav_links, site_slug, theme_slug) when is_list(nav_links) do
    Enum.map(nav_links, fn
      %{} = link -> normalize_preview_nav_link(link, site_slug, theme_slug)
      other -> raise "invalid nav link config: #{inspect(other)}"
    end)
  end

  defp normalize_preview_nav_links(nav_links, _site_slug, _theme_slug) do
    raise "invalid nav link config: #{inspect(nav_links)}"
  end

  @spec normalize_preview_nav_link(map(), String.t(), String.t()) :: map()
  defp normalize_preview_nav_link(link, site_slug, theme_slug) do
    href = Map.get(link, "href")

    if blank_preview_href?(href) do
      Map.put(link, "href", preview_nav_href(site_slug, theme_slug, Map.get(link, "label", "")))
    else
      link
    end
  end

  @spec normalize_preview_footer_links(term()) :: [map()]
  defp normalize_preview_footer_links(footer_links) when is_list(footer_links) do
    Enum.map(footer_links, fn
      %{} = link -> normalize_preview_footer_link(link)
      other -> raise "invalid footer link config: #{inspect(other)}"
    end)
  end

  defp normalize_preview_footer_links(footer_links) do
    raise "invalid footer link config: #{inspect(footer_links)}"
  end

  @spec normalize_preview_footer_link(map()) :: map()
  defp normalize_preview_footer_link(link) do
    href = Map.get(link, "href")

    if blank_preview_href?(href) do
      Map.put(link, "href", preview_footer_href(Map.get(link, "label", "")))
    else
      link
    end
  end

  @spec preview_nav_href(String.t(), String.t(), String.t()) :: String.t()
  defp preview_nav_href(site_slug, theme_slug, label) do
    slug = Slug.slugify(label)

    if slug == "" do
      raise "invalid preview nav label: #{inspect(label)}"
    end

    "#{preview_base_path(site_slug, theme_slug)}/tags/#{slug}"
  end

  @spec preview_footer_href(String.t()) :: String.t()
  defp preview_footer_href(label) do
    case String.downcase(String.trim(label)) do
      "privacy" -> "/privacy-policy"
      "terms" -> "/term-of-use"
      "terms of use" -> "/term-of-use"
      "term of use" -> "/term-of-use"
      other -> raise "invalid preview footer label: #{inspect(other)}"
    end
  end

  @spec preview_base_path(String.t(), String.t() | nil) :: String.t()
  defp preview_base_path(site_slug, theme_slug)
       when theme_slug in ["highway", "groovy", "brute", "transact"] do
    "/preview/#{theme_slug}/#{site_slug}"
  end

  defp preview_base_path(site_slug, _theme_slug), do: "/preview/#{site_slug}"

  @spec blank_preview_href?(term()) :: boolean()
  defp blank_preview_href?(value) when is_binary(value) do
    case String.trim(value) do
      "" -> true
      "#" -> true
      _ -> false
    end
  end

  defp blank_preview_href?(nil), do: true
  defp blank_preview_href?(_value), do: false

  @spec theme_cache_version(map(), ThemeHosting.t() | nil) :: String.t()
  defp theme_cache_version(site, hosting) do
    [
      Map.get(site, :updated_at),
      Map.get(site, :inserted_at),
      optional_map_get(hosting, :updated_at),
      optional_map_get(hosting, :inserted_at)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&timestamp_version/1)
    |> Enum.max(fn -> "theme-v1" end)
  end

  @spec timestamp_version(DateTime.t() | NaiveDateTime.t()) :: String.t()
  defp timestamp_version(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)
  defp timestamp_version(%NaiveDateTime{} = datetime), do: NaiveDateTime.to_iso8601(datetime)

  @spec distributed_ttl_ms() :: pos_integer()
  defp distributed_ttl_ms do
    Application.fetch_env!(:autopublish_ai, :cache)[:distributed_ttl_ms]
  end

  @spec optional_map_get(map() | nil, atom()) :: term() | nil
  defp optional_map_get(nil, _key), do: nil
  defp optional_map_get(map, key), do: Map.get(map, key)

  @spec demo_site(String.t()) :: map() | nil
  defp demo_site("organic-demo") do
    config =
      @default_theme_config
      |> Map.merge(%{
        "site_title" => "Verdant Atlas",
        "site_tagline" => "Field guides for agencies shipping managed blogs",
        "hero_title" => "Editorial demos for teams who want the blog already running",
        "hero_subtitle" =>
          "See how a hosted theme feels when the domain, queue, and publish layer are already wired together.",
        "subscribe_cta" => "Start this theme",
        "nav_links" => [
          %{"label" => "Playbooks", "href" => "/preview/organic-demo"},
          %{"label" => "Launch Logs", "href" => "/preview/organic-demo"},
          %{"label" => "Client Sites", "href" => "/preview/organic-demo"},
          %{"label" => "FAQ", "href" => "/preview/organic-demo"}
        ],
        "footer_tagline" =>
          "A warm editorial demo showing how branded managed blogs can launch without a CMS rebuild.",
        "social_links" => [
          %{"platform" => "Instagram", "href" => "https://instagram.com/verdantatlas"},
          %{"platform" => "Pinterest", "href" => "https://pinterest.com/verdantatlas"}
        ]
      })

    %{
      id: "organic-demo",
      slug: "organic-demo",
      name: "Verdant Atlas",
      primary_domain: "verdantatlas.autopublishai.com",
      status: "active",
      theme: %{"theme_slug" => "organic", "config" => config},
      theme_cache_version: "demo-theme-v1"
    }
  end

  defp demo_site("highway-demo") do
    config =
      @default_theme_config
      |> Map.merge(%{
        "site_title" => "Signal Ledger",
        "site_tagline" => "Operational playbooks for high-volume publishing teams",
        "hero_title" => "A darker newsroom layout for teams running multi-site delivery",
        "hero_subtitle" =>
          "Built for agencies that want the blog to feel like an ops console instead of a generic CMS theme.",
        "subscribe_cta" => "Adopt Highway",
        "nav_links" => [
          %{"label" => "Latest", "href" => "/preview/highway/highway-demo?tab=latest"},
          %{"label" => "Featured", "href" => "/preview/highway/highway-demo?tab=featured"},
          %{"label" => "Most Read", "href" => "/preview/highway/highway-demo?tab=most-read"},
          %{"label" => "Categories", "href" => "/preview/highway/highway-demo?tab=categories"}
        ],
        "footer_tagline" =>
          "A demo publication for ops-heavy agencies that ship content across multiple hosted sites.",
        "social_links" => [
          %{"platform" => "X", "href" => "https://x.com/signalledger"},
          %{"platform" => "GitHub", "href" => "https://github.com/signalledger"}
        ]
      })

    %{
      id: "highway-demo",
      slug: "highway-demo",
      name: "Signal Ledger",
      primary_domain: "signalledger.autopublishai.com",
      status: "active",
      theme: %{"theme_slug" => "highway", "config" => config},
      theme_cache_version: "demo-theme-v1"
    }
  end

  defp demo_site("brute-demo") do
    config =
      @default_theme_config
      |> Map.merge(%{
        "site_title" => "Brute Bulletin",
        "site_tagline" => "Punchy publishing for bold editorial teams",
        "hero_title" => "Big blocks. Loud headlines. Fast reading.",
        "hero_subtitle" =>
          "A bright brutalist layout for teams that want the managed blog to feel opinionated the moment it loads.",
        "subscribe_cta" => "Join the Bulletin",
        "nav_links" => [
          %{"label" => "Editorial", "href" => "/preview/brute/brute-demo/tags/editorial"},
          %{"label" => "Creators", "href" => "/preview/brute/brute-demo/tags/creators"},
          %{"label" => "Systems", "href" => "/preview/brute/brute-demo/tags/systems"},
          %{"label" => "Pricing", "href" => "/preview/brute/brute-demo/tags/pricing"}
        ],
        "footer_tagline" =>
          "A loud hosted theme for agencies that want more personality than a generic editorial shell.",
        "social_links" => [
          %{"platform" => "X", "href" => "https://x.com/brutebulletin"},
          %{"platform" => "Instagram", "href" => "https://instagram.com/brutebulletin"}
        ]
      })

    %{
      id: "brute-demo",
      slug: "brute-demo",
      name: "Brute Bulletin",
      primary_domain: "brutebulletin.autopublishai.com",
      status: "active",
      theme: %{"theme_slug" => "brute", "config" => config},
      theme_cache_version: "demo-theme-v1"
    }
  end

  defp demo_site("transact-demo") do
    config =
      @default_theme_config
      |> Map.merge(%{
        "site_title" => "Synapse",
        "site_tagline" => "Sleek publishing for tech, science, and culture",
        "hero_title" => "Welcome to Synapse!",
        "hero_subtitle" =>
          "A crisp magazine layout with featured coverage, latest posts, and a cleaner reading rhythm.",
        "subscribe_cta" => "Start Reading",
        "nav_links" => [
          %{"label" => "Science", "href" => "/preview/transact/transact-demo/tags/science"},
          %{"label" => "Culture", "href" => "/preview/transact/transact-demo/tags/culture"},
          %{"label" => "Systems", "href" => "/preview/transact/transact-demo/tags/systems"},
          %{"label" => "Design", "href" => "/preview/transact/transact-demo/tags/design"}
        ],
        "footer_tagline" =>
          "A premium hosted magazine theme for teams that want more structure than a typical blog grid.",
        "social_links" => [
          %{"platform" => "X", "href" => "https://x.com/synapsepub"},
          %{"platform" => "GitHub", "href" => "https://github.com/synapsepub"}
        ]
      })

    %{
      id: "transact-demo",
      slug: "transact-demo",
      name: "Synapse",
      primary_domain: "synapse.autopublishai.com",
      status: "active",
      theme: %{"theme_slug" => "transact", "config" => config},
      theme_cache_version: "demo-theme-v1"
    }
  end

  defp demo_site(_site_slug), do: nil

  @spec demo_articles(String.t()) :: list(Article.t()) | nil
  defp demo_articles("organic-demo") do
    [
      %Article{
        site_id: "organic-demo",
        status: "published",
        title: "How Northstar launched a branded blog in one afternoon",
        slug: "how-northstar-launched-a-branded-blog",
        meta_description:
          "A walkthrough of how an agency went from domain mapping to a publish-ready hosted blog before lunch.",
        inserted_at: ~N[2026-03-20 09:30:00],
        published_at: ~N[2026-03-20 09:30:00],
        content_markdown:
          "Northstar used the managed blog flow to skip theme setup, hosting tickets, and plugin audits.\n\nInstead of rebuilding a CMS, the team created a site, selected a theme, connected the custom domain, and opened the publish queue.\n\nBy the time the first article cleared review, the branded blog was already live on the client domain."
      },
      %Article{
        site_id: "organic-demo",
        status: "published",
        title: "Why agencies bundle hosting with publishing",
        slug: "why-agencies-bundle-hosting-with-publishing",
        meta_description:
          "The operational reason agencies make more margin when content delivery and hosting ship as one product.",
        inserted_at: ~N[2026-03-14 08:10:00],
        published_at: ~N[2026-03-14 08:10:00],
        content_markdown:
          "When publishing depends on a client CMS, every approval creates another handoff.\n\nBundling hosting with the content workflow removes that delay and turns the blog into a repeatable product.\n\nAgencies keep the branded surface while the platform handles uptime, theme delivery, and publish operations."
      },
      %Article{
        site_id: "organic-demo",
        status: "published",
        title: "The 7 launch checks before you map a client domain",
        slug: "the-7-launch-checks-before-you-map-a-client-domain",
        meta_description:
          "A simple preflight checklist for turning a managed blog into a client-facing production domain.",
        inserted_at: ~N[2026-03-08 12:00:00],
        published_at: ~N[2026-03-08 12:00:00],
        content_markdown:
          "A clean managed launch still needs deliberate checks.\n\nTeams should verify the theme, analytics, metadata, DNS target, SSL, and first publish queue before flipping the custom domain live.\n\nThat checklist is short enough to standardize, which is the point of a managed hosting surface."
      }
    ]
  end

  defp demo_articles("highway-demo") do
    [
      %Article{
        site_id: "highway-demo",
        status: "published",
        title: "What a publish queue should show before you automate approvals",
        slug: "what-a-publish-queue-should-show",
        meta_description:
          "The queue fields agencies need before letting articles move from draft to publish without manual spreadsheet checks.",
        inserted_at: ~N[2026-03-24 11:15:00],
        published_at: ~N[2026-03-24 11:15:00],
        content_markdown:
          "Automation only works when the queue exposes the real decision points.\n\nTeams need visibility into article status, source inputs, destination site, and publish readiness before approvals can be delegated.\n\nHighway is designed to make that queue legible for operators, not just pleasant for readers."
      },
      %Article{
        site_id: "highway-demo",
        status: "published",
        title: "How to theme a managed blog without touching the CMS",
        slug: "how-to-theme-a-managed-blog-without-touching-the-cms",
        meta_description:
          "Why theme changes move faster when the managed blog owns presentation instead of depending on a client CMS stack.",
        inserted_at: ~N[2026-03-17 14:05:00],
        published_at: ~N[2026-03-17 14:05:00],
        content_markdown:
          "Traditional CMS theming couples design updates to hosting, plugin state, and client admin access.\n\nManaged themes avoid that by keeping the presentation layer inside the platform while preserving the client brand surface.\n\nThat lets operators restyle quickly without reopening the CMS."
      },
      %Article{
        site_id: "highway-demo",
        status: "published",
        title: "When to split one agency brand into multiple hosted sites",
        slug: "when-to-split-one-agency-brand-into-multiple-hosted-sites",
        meta_description:
          "A practical guide to deciding when one client account needs distinct hosted blog surfaces for separate audiences.",
        inserted_at: ~N[2026-03-09 16:40:00],
        published_at: ~N[2026-03-09 16:40:00],
        content_markdown:
          "A single client account can still need multiple content surfaces.\n\nThe split usually happens when audiences, product lines, or sales motions diverge enough that one blog slows down both publishing and measurement.\n\nManaged hosting makes the split operationally cheap because the second site reuses the same workflow instead of creating a second stack."
      }
    ]
  end

  defp demo_articles("brute-demo") do
    [
      %Article{
        site_id: "brute-demo",
        status: "published",
        title: "Why bold editorial layouts still convert readers into subscribers",
        slug: "why-bold-editorial-layouts-still-convert-readers-into-subscribers",
        meta_description:
          "What happens when a hosted blog stops looking generic and starts signaling a strong point of view.",
        inserted_at: ~N[2026-03-26 10:20:00],
        published_at: ~N[2026-03-26 10:20:00],
        content_markdown:
          "Strong visual rhythm helps readers understand where to look first.\n\nFor managed blogs, that matters because the theme is doing real conversion work before anyone reads the second paragraph.\n\nThe point of Brute is not decoration. It is faster recognition, sharper sectioning, and a stronger subscription ask."
      },
      %Article{
        site_id: "brute-demo",
        status: "published",
        title: "How agencies package a loud theme without making the workflow messy",
        slug: "how-agencies-package-a-loud-theme-without-making-the-workflow-messy",
        meta_description:
          "A theme can feel expressive without turning approvals, publishing, and review into a design project.",
        inserted_at: ~N[2026-03-18 09:00:00],
        published_at: ~N[2026-03-18 09:00:00],
        content_markdown:
          "Operators do not need fragile theme logic to ship a bold reading surface.\n\nThe hosted layout can stay opinionated while the publishing system underneath remains predictable.\n\nThat separation is what makes expressive themes practical at agency scale."
      },
      %Article{
        site_id: "brute-demo",
        status: "published",
        title: "The case for visible authorship on managed client blogs",
        slug: "the-case-for-visible-authorship-on-managed-client-blogs",
        meta_description:
          "Author rails, bylines, and identity blocks make editorial blogs feel more credible without slowing the queue.",
        inserted_at: ~N[2026-03-10 13:40:00],
        published_at: ~N[2026-03-10 13:40:00],
        content_markdown:
          "Readers trust a blog more when they can see who is writing it.\n\nThat does not require a complex CMS setup.\n\nA hosted theme can make authors visible by default, which is exactly what the Brute layout is designed to do."
      }
    ]
  end

  defp demo_articles("transact-demo") do
    [
      %Article{
        site_id: "transact-demo",
        status: "published",
        title: "How operators build a newsroom that keeps publishing",
        slug: "how-operators-build-a-newsroom-that-keeps-publishing",
        meta_description:
          "A featured-post look at the systems behind consistent output for modern editorial teams.",
        inserted_at: ~N[2026-03-25 08:45:00],
        published_at: ~N[2026-03-25 08:45:00],
        content_markdown:
          "Editorial teams do not need more tabs. They need a cleaner publishing rhythm.\n\nTransact is built for publications that want a calmer, more structured reading surface.\n\nThe workflow can stay operational while the front-end feels like a magazine instead of a queue."
      },
      %Article{
        site_id: "transact-demo",
        status: "published",
        title: "Why featured posts matter when every article is competing for attention",
        slug: "why-featured-posts-matter-when-every-article-is-competing-for-attention",
        meta_description:
          "Featured coverage gives teams a clearer way to signal depth, priority, and editorial intent.",
        inserted_at: ~N[2026-03-16 11:30:00],
        published_at: ~N[2026-03-16 11:30:00],
        content_markdown:
          "The homepage should not treat every story the same.\n\nA featured rail tells the reader what matters now and gives the publication a stronger editorial hierarchy.\n\nThat is the core reading pattern the Transact theme leans into."
      },
      %Article{
        site_id: "transact-demo",
        status: "published",
        title: "The quiet advantage of a tag-driven layout for recurring coverage",
        slug: "the-quiet-advantage-of-a-tag-driven-layout-for-recurring-coverage",
        meta_description:
          "Popular tags and related groupings make a hosted publication easier to scan and revisit.",
        inserted_at: ~N[2026-03-07 15:10:00],
        published_at: ~N[2026-03-07 15:10:00],
        content_markdown:
          "When a blog covers a few repeated beats, tags become navigation, not metadata.\n\nA theme that shows them clearly keeps the archive useful.\n\nThat is why Transact makes topic grouping visible from the first screen."
      }
    ]
  end

  defp demo_articles(_site_id), do: nil

  @spec demo_site_for_theme_slug!(String.t()) :: map()
  defp demo_site_for_theme_slug!("organic"), do: demo_site("organic-demo")
  defp demo_site_for_theme_slug!("highway"), do: demo_site("highway-demo")
  defp demo_site_for_theme_slug!("brute"), do: demo_site("brute-demo")
  defp demo_site_for_theme_slug!("transact"), do: demo_site("transact-demo")

  @spec demo_preview_url(String.t(), String.t()) :: String.t()
  defp demo_preview_url(theme_slug, slug), do: preview_base_path(slug, theme_slug)
end
