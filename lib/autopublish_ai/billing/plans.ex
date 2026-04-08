defmodule AutopublishAi.Billing.Plans do
  @moduledoc "Canonical pricing and entitlement catalog for workspace plans."

  @frontier_models [
    "openai/gpt-5.4",
    "openai/gpt-5.3-codex",
    "anthropic/claude-sonnet-4.6",
    "google/gemini-3.1-pro-preview"
  ]

  @plans %{
    "free" => %{
      key: "free",
      name: "Free",
      monthly_price_usd: 0,
      included_sites: 1,
      included_seats: 1,
      base_ai_posts: 5,
      extra_site_price_usd: nil,
      extra_posts_per_site: 0,
      extra_seats_per_site: 0,
      custom_domains_per_site: 0,
      models: ["xiaomi/mimo-v2-flash"],
      model_access_copy: "Xiaomi / Mimo-v2-flash only",
      theme_bundle: "Basic themes (platform branding)",
      managed_theme: true,
      max_pages: 50,
      storage_mb: 100,
      dashboard_note: "1 subdomain site · 5 AI posts",
      upgrade_label: "Upgrade to Starter",
      upgrade_copy: "1 custom domain · 1 seat · 50 AI posts"
    },
    "starter" => %{
      key: "starter",
      name: "Starter",
      monthly_price_usd: 29,
      included_sites: 1,
      included_seats: 1,
      base_ai_posts: 50,
      extra_site_price_usd: nil,
      extra_posts_per_site: 0,
      extra_seats_per_site: 0,
      custom_domains_per_site: 1,
      models: ["minimax/minimax-m2.7"],
      model_access_copy: "Minimax / M2.7 only",
      theme_bundle: "Standard themes",
      managed_theme: true,
      max_pages: 250,
      storage_mb: 500,
      dashboard_note: "1 custom domain · 1 seat · 50 AI posts",
      upgrade_label: "Upgrade to Pro",
      upgrade_copy: "Frontier models · extra sites for $30/site"
    },
    "pro" => %{
      key: "pro",
      name: "Pro",
      monthly_price_usd: 99,
      included_sites: 1,
      included_seats: 1,
      base_ai_posts: 100,
      extra_site_price_usd: 30,
      extra_posts_per_site: 100,
      extra_seats_per_site: 0,
      custom_domains_per_site: 1,
      models: @frontier_models,
      model_access_copy: "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview",
      theme_bundle: "All themes",
      managed_theme: true,
      max_pages: 2_500,
      storage_mb: 5_000,
      dashboard_note: "1 site · 1 seat · 100 AI posts · +$30/site",
      upgrade_label: "Upgrade to Scale",
      upgrade_copy: "10 sites · 20 seats · +$25/site adds 2 seats"
    },
    "scale" => %{
      key: "scale",
      name: "Scale",
      monthly_price_usd: 299,
      included_sites: 10,
      included_seats: 20,
      base_ai_posts: :unlimited,
      extra_site_price_usd: 25,
      extra_posts_per_site: 100,
      extra_seats_per_site: 2,
      custom_domains_per_site: 1,
      models: @frontier_models,
      model_access_copy: "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview",
      theme_bundle: "All Pro features",
      managed_theme: true,
      max_pages: 10_000,
      storage_mb: 20_000,
      dashboard_note: "10 sites · 20 seats · unlimited AI posts · +$25/site",
      upgrade_label: "Manage add-ons",
      upgrade_copy: "$25/site adds 100 AI posts and +2 seats"
    }
  }

  @ordered_plan_keys ["free", "starter", "pro", "scale"]

  @type plan_key :: String.t()
  @type subscription_like :: %{
          required(:plan_key) => plan_key(),
          optional(:extra_site_count) => integer()
        }

  @spec ordered_plan_keys() :: [plan_key()]
  def ordered_plan_keys, do: @ordered_plan_keys

  @spec plan!(plan_key()) :: map()
  def plan!(plan_key), do: Map.fetch!(@plans, plan_key)

  @spec display_name(plan_key()) :: String.t()
  def display_name(plan_key), do: plan!(plan_key).name

  @spec upgrade_target(plan_key()) :: plan_key() | nil
  def upgrade_target("free"), do: "starter"
  def upgrade_target("starter"), do: "pro"
  def upgrade_target("pro"), do: "scale"
  def upgrade_target("scale"), do: nil
  def upgrade_target(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec models_for_plan(plan_key()) :: [String.t()]
  def models_for_plan(plan_key), do: plan!(plan_key).models

  @spec default_model_for_plan(plan_key()) :: String.t()
  def default_model_for_plan(plan_key), do: plan_key |> models_for_plan() |> List.first()

  @spec extra_site_count(subscription_like() | plan_key()) :: non_neg_integer()
  def extra_site_count(plan_key) when is_binary(plan_key), do: 0

  def extra_site_count(%{} = subscription_like) do
    case Map.get(subscription_like, :extra_site_count) ||
           Map.get(subscription_like, "extra_site_count") do
      nil -> 0
      count when is_integer(count) and count >= 0 -> count
      other -> raise("extra_site_count must be a non-negative integer, got #{inspect(other)}")
    end
  end

  @spec effective_site_limit(subscription_like() | plan_key()) :: non_neg_integer()
  def effective_site_limit(plan_key) when is_binary(plan_key) do
    plan!(plan_key).included_sites
  end

  def effective_site_limit(%{} = subscription_like) do
    plan = plan!(Map.fetch!(subscription_like, :plan_key))
    plan.included_sites + extra_site_count(subscription_like)
  end

  @spec effective_custom_domain_limit(subscription_like() | plan_key()) :: non_neg_integer()
  def effective_custom_domain_limit(plan_key) when is_binary(plan_key) do
    plan = plan!(plan_key)
    plan.included_sites * plan.custom_domains_per_site
  end

  def effective_custom_domain_limit(%{} = subscription_like) do
    plan = plan!(Map.fetch!(subscription_like, :plan_key))
    effective_site_limit(subscription_like) * plan.custom_domains_per_site
  end

  @spec custom_domain_limit_for_site(plan_key()) :: non_neg_integer()
  def custom_domain_limit_for_site(plan_key), do: plan!(plan_key).custom_domains_per_site

  @spec effective_seat_limit(subscription_like() | plan_key()) :: non_neg_integer()
  def effective_seat_limit(plan_key) when is_binary(plan_key) do
    plan!(plan_key).included_seats
  end

  def effective_seat_limit(%{} = subscription_like) do
    plan = plan!(Map.fetch!(subscription_like, :plan_key))
    plan.included_seats + extra_site_count(subscription_like) * plan.extra_seats_per_site
  end

  @spec effective_post_limit(subscription_like() | plan_key()) :: non_neg_integer() | :unlimited
  def effective_post_limit(plan_key) when is_binary(plan_key) do
    plan!(plan_key).base_ai_posts
  end

  def effective_post_limit(%{} = subscription_like) do
    plan = plan!(Map.fetch!(subscription_like, :plan_key))

    case plan.base_ai_posts do
      :unlimited -> :unlimited
      base_limit -> base_limit + extra_site_count(subscription_like) * plan.extra_posts_per_site
    end
  end

  @spec paid?(plan_key()) :: boolean()
  def paid?("free"), do: false
  def paid?(plan_key), do: plan!(plan_key).monthly_price_usd > 0

  @spec extra_sites_allowed?(plan_key()) :: boolean()
  def extra_sites_allowed?(plan_key), do: not is_nil(plan!(plan_key).extra_site_price_usd)

  @spec add_on_copy(plan_key()) :: String.t() | nil
  def add_on_copy(plan_key) do
    plan = plan!(plan_key)

    case plan.extra_site_price_usd do
      nil ->
        nil

      price ->
        "$#{price}/site adds #{plan.extra_posts_per_site} AI posts" <>
          if(plan.extra_seats_per_site > 0, do: " + #{plan.extra_seats_per_site} seats", else: "")
    end
  end

  @spec ai_post_limit_label(subscription_like() | plan_key()) :: String.t()
  def ai_post_limit_label(subscription_like_or_key) do
    case effective_post_limit(subscription_like_or_key) do
      :unlimited -> "Unlimited AI posts"
      limit -> "#{limit} AI posts"
    end
  end

  @spec managed_theme_allowed?(plan_key()) :: boolean()
  def managed_theme_allowed?(plan_key), do: plan!(plan_key).managed_theme == true

  @spec max_pages(plan_key()) :: non_neg_integer()
  def max_pages(plan_key), do: plan!(plan_key).max_pages

  @spec storage_mb(plan_key()) :: non_neg_integer()
  def storage_mb(plan_key), do: plan!(plan_key).storage_mb

  @spec marketing_plan_cards() :: [map()]
  def marketing_plan_cards do
    Enum.map(@ordered_plan_keys, &marketing_plan_card/1)
  end

  @spec billing_features(plan_key()) :: [String.t()]
  def billing_features(plan_key), do: marketing_features(plan_key)

  @spec pricing_hero_body() :: String.t()
  def pricing_hero_body do
    starter = plan!("starter")
    pro = plan!("pro")
    scale = plan!("scale")

    "Start with #{starter.included_sites} managed site on #{starter.name}, unlock frontier models on #{pro.name}, or move to #{scale.name} when the roster needs #{scale.included_sites} managed blogs and #{scale.included_seats} seats."
  end

  @spec pricing_hero_note() :: String.t()
  def pricing_hero_note do
    "Every plan keeps site capacity, seat capacity, and AI model access explicit before you buy."
  end

  @spec pricing_hero_highlights() :: [map()]
  def pricing_hero_highlights do
    starter = plan!("starter")
    pro = plan!("pro")
    scale = plan!("scale")

    [
      %{
        icon: "circle-dot",
        title: "Starter from $#{starter.monthly_price_usd}",
        body:
          "#{starter.included_sites} custom-domain site, #{starter.base_ai_posts} AI posts, and #{starter.included_seats} seat."
      },
      %{
        icon: "sparkles",
        title: "Frontier models on Pro",
        body: "#{pro.model_access_copy} start at $#{pro.monthly_price_usd}."
      },
      %{
        icon: "arrow-up-right",
        title: "Scale includes #{scale.included_sites} sites",
        body:
          "#{scale.name} includes #{scale.included_sites} sites and #{scale.included_seats} seats, then every extra site is $#{scale.extra_site_price_usd} with #{scale.extra_posts_per_site} AI posts plus #{scale.extra_seats_per_site} seats."
      }
    ]
  end

  @spec landing_visual_callout() :: map()
  def landing_visual_callout do
    pro = plan!("pro")

    %{
      eyebrow: "#{pro.name} add-on",
      value: "$#{pro.extra_site_price_usd}/site",
      body:
        "Each extra #{pro.name} site adds #{pro.extra_posts_per_site} AI posts once you outgrow the first client blog."
    }
  end

  @spec pricing_visual_callout() :: map()
  def pricing_visual_callout do
    scale = plan!("scale")

    %{
      eyebrow: "#{scale.name} add-on math",
      value: "$#{scale.extra_site_price_usd}/site",
      body:
        "Each extra #{scale.name} site adds #{scale.extra_posts_per_site} AI posts and +#{scale.extra_seats_per_site} seats."
    }
  end

  @spec pricing_faq_items() :: [map()]
  def pricing_faq_items do
    [
      %{
        question: "Can we keep human review?",
        answer: "Yes. You can pause at any step, edit the draft, and approve before publish."
      },
      %{
        question: "How does per-site pricing work?",
        answer: pricing_add_on_answer()
      },
      %{
        question: "Can I publish to WordPress or Shopify?",
        answer:
          "Yes — WordPress, Shopify, and Ghost are supported as publish destinations. Your primary blog runs on our managed platform; CMS connectors are an optional export layer."
      },
      %{
        question: "How many sites can I manage?",
        answer: pricing_capacity_answer()
      }
    ]
  end

  @spec plan_comparison() :: map()
  def plan_comparison do
    %{
      columns: plan_comparison_columns(),
      categories: plan_comparison_categories()
    }
  end

  @spec competitor_comparison() :: map()
  def competitor_comparison do
    %{
      columns: [
        %{name: "AutoPublish AI", highlight: true},
        %{name: "BlogSEO.ai", highlight: false},
        %{name: "Ghost", highlight: false},
        %{name: "WordPress", highlight: false},
        %{name: "Custom CMS", highlight: false}
      ],
      categories: [
        %{
          name: "Managed Platform",
          rows: [
            %{
              feature: "Fully managed blog hosting",
              values: ["✓", "✗", "Ghost Pro only", "✗ (self-host)", "✗"]
            },
            %{
              feature: "Time to first published post",
              values: ["5 minutes", "3–7 days ‡", "~1 day", "1–2 days", "Weeks"]
            },
            %{
              feature: "Included CDN & edge caching",
              values: ["✓", "✗", "Paid add-on", "Plugin required", "Separate service"]
            },
            %{
              feature: "95+ Lighthouse performance",
              values: ["✓", "✗", "✗", "Rarely", "Requires tuning"]
            },
            %{
              feature: "Auto SSL & security updates",
              values: ["✓", "N/A", "Ghost Pro only", "Your problem", "Your problem"]
            },
            %{
              feature: "Zero infrastructure maintenance",
              values: ["✓", "✗", "Ghost Pro only", "✗", "✗"]
            }
          ]
        },
        %{
          name: "Blog Design & Experience",
          rows: [
            %{
              feature: "Themeable blogs built for businesses",
              values: ["✓", "✗", "Partial", "✓ (plugins)", "Custom build"]
            },
            %{feature: "Designed for content agencies", values: ["✓", "✗", "✗", "✗", "✗"]},
            %{feature: "Comment sections built-in", values: ["✓", "✗", "✓", "✓", "Custom build"]},
            %{
              feature: "White-label client branding",
              values: ["✓ (Scale)", "✗", "✗", "✗", "Custom build"]
            },
            %{
              feature: "Zero-maintenance blog themes",
              values: ["✓", "✗", "Manual updates", "Plugin updates", "Full build"]
            },
            %{
              feature: "Multi-site client dashboard",
              values: ["✓", "✗", "✗", "✗", "Custom build"]
            }
          ]
        },
        %{
          name: "AI & SEO Power",
          rows: [
            %{
              feature: "AI article generation",
              values: ["✓", "✓", "✗", "Plugin only", "Custom build"]
            },
            %{feature: "Frontier models on Pro + Scale", values: ["✓", "✗", "✗", "✗", "✗"]},
            %{
              feature: "Programmatic SEO at scale",
              values: ["✓", "Partial", "✗", "Plugin only", "✗"]
            },
            %{
              feature: "AI search visibility (AEO / LLM SEO)",
              values: ["✓", "Partial", "✗", "✗", "✗"]
            },
            %{feature: "Auto keyword research", values: ["✓", "✓", "✗", "Plugin only", "✗"]},
            %{feature: "Internal link automation", values: ["✓", "✗", "✗", "Plugin only", "✗"]},
            %{
              feature: "YouTube → blog post conversion",
              values: ["✓", "✓", "✗", "Plugin only", "✗"]
            },
            %{
              feature: "Scheduled auto-blogging",
              values: ["✓", "Partial", "✗", "Plugin only", "Custom build"]
            }
          ]
        },
        %{
          name: "Scale & Agency Operations",
          rows: [
            %{
              feature: "Manage multiple client sites in one dashboard",
              values: ["✓", "✗", "✗", "✗ (separate installs)", "Custom build"]
            },
            %{feature: "Multi-author support", values: ["✓", "✗", "✓", "✓", "Custom build"]},
            %{
              feature: "Per-site analytics dashboard",
              values: ["✓", "✗", "✗", "Plugin only", "Custom build"]
            },
            %{
              feature: "Agency white-label",
              values: ["✓ (Scale)", "✗", "✗", "✗", "Custom build"]
            },
            %{
              feature: "Bulk publish across sites",
              values: ["✓ (Scale)", "✗", "✗", "✗", "Custom build"]
            },
            %{
              feature: "Google Search Console integration",
              values: ["✓", "✓", "✗", "Plugin only", "Custom build"]
            }
          ]
        },
        %{
          name: "Real Monthly Cost (5 Client Sites)",
          rows: competitor_cost_rows()
        }
      ],
      footnote:
        "‡ BlogSEO.ai requires you to set up and maintain a separate CMS (Ghost, WordPress, etc.), configure integrations, and arrange hosting before a single post can go live. That means 3–7 days of setup and additional monthly costs for hosting plus CMS fees on top of the BlogSEO subscription. Cost comparison reflects 5-site agency scenario."
    }
  end

  @spec agency_economics_story() :: map()
  def agency_economics_story do
    %{
      type: "story-snapshot",
      eyebrow: "Agency economics",
      title: "Agency economics",
      body:
        "The first client site is the expensive one. After that, AutoPublish AI behaves like managed client-site infrastructure instead of another per-seat SaaS bill.",
      quote:
        "The platform has to behave like client-site infrastructure, not seat-based software, once the roster starts compounding.",
      person: "Agency owner lens",
      company: "Modeled from the current site and seat contract",
      metrics: [
        %{
          label: "Scale baseline",
          value: scale_base_per_site_label(),
          note: "10 managed sites included before any add-ons"
        },
        %{
          label: "Extra Scale site",
          value: "$#{plan!("scale").extra_site_price_usd}/site",
          note:
            "+#{plan!("scale").extra_posts_per_site} AI posts and +#{plan!("scale").extra_seats_per_site} seats"
        },
        %{
          label: "5-site Pro example",
          value: five_site_pro_total_label(),
          note: "#{five_site_pro_cost_per_site_label()} for five managed client blogs"
        }
      ],
      before: %{
        label: "Before AutoPublish AI",
        items: [
          "Every client blog meant another CMS install, hosting invoice, and plugin stack.",
          "Per-site margin disappeared into copy-paste publishing and maintenance overhead.",
          "Capacity math for sites, seats, and AI output lived in separate tools."
        ]
      },
      after: %{
        label: "After AutoPublish AI",
        items: [
          "One platform bill covers the managed blogs, CDN, and the publish workflow.",
          "Add-on math stays explicit: $30/site on Pro or $25/site on Scale.",
          "Site count, seat count, and AI post capacity scale together as the client roster grows."
        ]
      }
    }
  end

  @spec marketing_plan_card(plan_key()) :: map()
  defp marketing_plan_card(plan_key) do
    plan = plan!(plan_key)

    %{
      key: plan_key,
      name: plan.name,
      badge: marketing_badge(plan_key),
      price: "$#{plan.monthly_price_usd}",
      price_suffix: "/ month",
      per_site: marketing_per_site_copy(plan_key),
      note: marketing_note(plan_key),
      featured: plan_key == "pro",
      cta_label: marketing_cta_label(plan_key),
      cta_href: "/auth",
      cta_variant: marketing_cta_variant(plan_key),
      features: marketing_features(plan_key)
    }
  end

  @spec marketing_badge(plan_key()) :: String.t() | nil
  defp marketing_badge("pro"), do: "MOST POPULAR"
  defp marketing_badge(_plan_key), do: nil

  @spec marketing_cta_label(plan_key()) :: String.t()
  defp marketing_cta_label("free"), do: "Get started free"
  defp marketing_cta_label("starter"), do: "Launch your blog →"
  defp marketing_cta_label("pro"), do: "Unlock frontier models →"
  defp marketing_cta_label("scale"), do: "Run your entire agency on this →"
  defp marketing_cta_label(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec marketing_cta_variant(plan_key()) :: String.t()
  defp marketing_cta_variant("free"), do: "ghost"
  defp marketing_cta_variant("starter"), do: "primary"
  defp marketing_cta_variant("pro"), do: "lime"
  defp marketing_cta_variant("scale"), do: "violet"
  defp marketing_cta_variant(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec marketing_note(plan_key()) :: String.t()
  defp marketing_note("free"), do: "1 site · 1 seat · 5 AI posts"
  defp marketing_note("starter"), do: "1 site · 1 seat · 50 AI posts"
  defp marketing_note("pro"), do: "1 site · 1 seat · 100 AI posts · +$30/site"
  defp marketing_note("scale"), do: "10 sites · 20 seats · unlimited AI posts · +$25/site"
  defp marketing_note(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec marketing_per_site_copy(plan_key()) :: String.t() | nil
  defp marketing_per_site_copy("pro"),
    do: "$99 for the first site, then $30 for every extra managed blog"

  defp marketing_per_site_copy("scale"),
    do: "#{scale_base_per_site_label()} across the included 10 sites"

  defp marketing_per_site_copy(_plan_key), do: nil

  @spec marketing_features(plan_key()) :: [String.t()]
  defp marketing_features("free") do
    [
      "1 managed blog (subdomain only)",
      "5 AI posts per month",
      "Basic themes (platform branding)",
      "1 seat",
      "Xiaomi / Mimo-v2-flash only",
      "Manual publish"
    ]
  end

  defp marketing_features("starter") do
    [
      "1 custom-domain site",
      "50 AI posts per month",
      "Standard themes",
      "1 seat",
      "Minimax / M2.7 only"
    ]
  end

  defp marketing_features("pro") do
    [
      "1 custom-domain site",
      "$30/site adds 100 AI posts",
      "100 AI posts per month",
      "All content themes",
      "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview",
      "1 seat"
    ]
  end

  defp marketing_features("scale") do
    [
      "10 custom-domain sites",
      "$25/site adds 100 AI posts + 2 seats",
      "Unlimited AI posts",
      "All content themes",
      "All frontier models except Opus",
      "20 seats included",
      "Bulk publish & scheduling",
      "White-label branding",
      "Priority publishing infra"
    ]
  end

  defp marketing_features(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec plan_comparison_columns() :: [map()]
  defp plan_comparison_columns do
    Enum.map(marketing_plan_cards(), fn card ->
      %{
        name: card.name,
        price: String.replace_suffix(card.price, "", "/mo"),
        cta_label: card.cta_label,
        cta_href: card.cta_href,
        cta_variant: card.cta_variant,
        highlight: card.key == "pro"
      }
    end)
  end

  @spec plan_comparison_categories() :: [map()]
  defp plan_comparison_categories do
    [
      %{
        name: "Managed Sites & Publishing",
        rows: [
          %{
            feature: "Managed blog sites",
            values: Enum.map(@ordered_plan_keys, &managed_blog_value/1)
          },
          %{
            feature: "Extra client sites",
            values: Enum.map(@ordered_plan_keys, &extra_site_value/1)
          },
          %{
            feature: "Custom domain",
            values: Enum.map(@ordered_plan_keys, &custom_domain_value/1)
          },
          %{feature: "Scheduled publishing", values: ["✗", "✓", "✓", "✓"]},
          %{feature: "Auto-blogging (set-and-forget)", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Bulk article publish", values: ["✗", "✗", "✗", "✓"]},
          %{feature: "WordPress & Shopify export", values: ["✓", "✓", "✓", "✓"]}
        ]
      },
      %{
        name: "AI & Content Generation",
        rows: [
          %{
            feature: "AI posts per month",
            values: Enum.map(@ordered_plan_keys, &ai_post_limit_matrix_value/1)
          },
          %{feature: "AI model tier", values: Enum.map(@ordered_plan_keys, &model_tier_value/1)},
          %{
            feature: "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview",
            values: Enum.map(@ordered_plan_keys, &frontier_model_value/1)
          },
          %{feature: "Keyword research", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "AI-generated titles & outlines", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "Programmatic SEO", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Internal link automation", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "YouTube → blog conversion", values: ["✗", "✓", "✓", "✓"]},
          %{feature: "Human review before publish", values: ["✓", "✓", "✓", "✓"]}
        ]
      },
      %{
        name: "Blog Design & Themes",
        rows: [
          %{
            feature: "Themeable managed blog",
            values: Enum.map(@ordered_plan_keys, &theme_bundle_value/1)
          },
          %{feature: "Platform branding removed", values: ["✗", "✓", "✓", "✓"]},
          %{feature: "White-label (your brand)", values: ["✗", "✗", "✗", "✓"]},
          %{feature: "Comment sections", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "High-perf hosting (95+ Lighthouse)", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "CDN delivery included", values: ["✓", "✓", "✓", "✓"]}
        ]
      },
      %{
        name: "SEO & Analytics",
        rows: [
          %{feature: "Google Search Console integration", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "Per-site SEO analytics", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Site inspector tool", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "AI search visibility (AEO)", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Schema.org / JSON-LD markup", values: ["✓", "✓", "✓", "✓"]},
          %{feature: "Auto-sitemap generation", values: ["✓", "✓", "✓", "✓"]}
        ]
      },
      %{
        name: "Team & Collaboration",
        rows: [
          %{
            feature: "Team users",
            values: Enum.map(@ordered_plan_keys, &Integer.to_string(plan!(&1).included_seats))
          },
          %{
            feature: "Extra seats from site add-ons",
            values: Enum.map(@ordered_plan_keys, &extra_seat_value/1)
          },
          %{feature: "Multi-author bylines", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Role-based permissions", values: ["✗", "✗", "✓", "✓"]},
          %{feature: "Priority support", values: ["✗", "✗", "✗", "✓"]}
        ]
      }
    ]
  end

  @spec competitor_cost_rows() :: [map()]
  defp competitor_cost_rows do
    [
      %{
        feature: "Platform base price",
        values: [five_site_pro_total_label(), "~$150/mo", "$55/mo", "~$50/mo", "$0 (build cost)"]
      },
      %{
        feature: "Hosting (5 sites)",
        values: ["Included ✓", "$60–120/mo extra", "$55/mo extra", "$50–100/mo", "$100+/mo"]
      },
      %{
        feature: "CMS / plugin licenses",
        values: ["Included ✓", "CMS costs extra", "Included", "$50–200/mo", "Engineering time"]
      },
      %{
        feature: "Dev & maintenance overhead",
        values: [
          "None ✓",
          "Each integration",
          "Manual updates",
          "Ongoing plugins",
          "Full engineering"
        ]
      },
      %{
        feature: "True all-in monthly cost",
        values: [
          five_site_pro_total_label() <> " ✓",
          "$250–400/mo",
          "$90–150/mo",
          "$200–400/mo",
          "$3,000+ build"
        ]
      },
      %{
        feature: "Cost per client site",
        values: [
          five_site_pro_cost_per_site_label() <> " ✓",
          "$50–80/site",
          "$18–30/site",
          "$40–80/site",
          "Thousands"
        ]
      }
    ]
  end

  @spec managed_blog_value(plan_key()) :: String.t()
  defp managed_blog_value("free"), do: "1 subdomain"
  defp managed_blog_value("starter"), do: "1 custom-domain site"
  defp managed_blog_value("pro"), do: "1 custom-domain site"
  defp managed_blog_value("scale"), do: "10 custom-domain sites"
  defp managed_blog_value(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec extra_site_value(plan_key()) :: String.t()
  defp extra_site_value("free"), do: "✗"
  defp extra_site_value("starter"), do: "✗"
  defp extra_site_value("pro"), do: "+$30/mo each"
  defp extra_site_value("scale"), do: "+$25/mo each"
  defp extra_site_value(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec custom_domain_value(plan_key()) :: String.t()
  defp custom_domain_value("free"), do: "✗"
  defp custom_domain_value("starter"), do: "1 included"
  defp custom_domain_value("pro"), do: "1 per site"
  defp custom_domain_value("scale"), do: "1 per site"
  defp custom_domain_value(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec ai_post_limit_matrix_value(plan_key()) :: String.t()
  defp ai_post_limit_matrix_value(plan_key),
    do: ai_post_limit_label(plan_key) |> String.replace(" AI posts", "")

  @spec model_tier_value(plan_key()) :: String.t()
  defp model_tier_value("free"), do: "Xiaomi / Mimo-v2-flash"
  defp model_tier_value("starter"), do: "Minimax / M2.7"
  defp model_tier_value("pro"), do: "Frontier models"
  defp model_tier_value("scale"), do: "Frontier models"
  defp model_tier_value(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec frontier_model_value(plan_key()) :: String.t()
  defp frontier_model_value("pro"), do: "✓"
  defp frontier_model_value("scale"), do: "✓"
  defp frontier_model_value(_plan_key), do: "✗"

  @spec theme_bundle_value(plan_key()) :: String.t()
  defp theme_bundle_value("free"), do: "Basic (branded)"
  defp theme_bundle_value("starter"), do: "Standard"
  defp theme_bundle_value("pro"), do: "All themes"
  defp theme_bundle_value("scale"), do: "All Pro features"
  defp theme_bundle_value(plan_key), do: raise("unknown plan_key #{plan_key}")

  @spec extra_seat_value(plan_key()) :: String.t()
  defp extra_seat_value("scale"), do: "+2 per extra site"
  defp extra_seat_value(_plan_key), do: "✗"

  @spec pricing_add_on_answer() :: String.t()
  defp pricing_add_on_answer do
    pro = plan!("pro")
    scale = plan!("scale")

    "Free and Starter include one site. #{pro.name} starts with #{pro.included_sites} site and adds more for $#{pro.extra_site_price_usd}/site. #{scale.name} includes #{scale.included_sites} sites and #{scale.included_seats} seats, then every extra #{scale.name} site is $#{scale.extra_site_price_usd} with +#{scale.extra_posts_per_site} AI posts and +#{scale.extra_seats_per_site} seats."
  end

  @spec pricing_capacity_answer() :: String.t()
  defp pricing_capacity_answer do
    scale = plan!("scale")

    "Free and Starter include one site. Pro includes one site and extra sites are $30/mo each. #{scale.name} includes #{scale.included_sites} sites and #{scale.included_seats} seats, then extra sites are $#{scale.extra_site_price_usd}/mo each with +#{scale.extra_posts_per_site} AI posts and +#{scale.extra_seats_per_site} seats."
  end

  @spec scale_base_per_site_label() :: String.t()
  defp scale_base_per_site_label do
    "$#{plan!("scale").extra_site_price_usd}/site"
  end

  @spec five_site_pro_total_label() :: String.t()
  defp five_site_pro_total_label do
    "$#{five_site_pro_total()}"
  end

  @spec five_site_pro_total() :: non_neg_integer()
  defp five_site_pro_total do
    pro = plan!("pro")
    pro.monthly_price_usd + 4 * pro.extra_site_price_usd
  end

  @spec five_site_pro_cost_per_site_label() :: String.t()
  defp five_site_pro_cost_per_site_label do
    rounded = round(five_site_pro_total() / 5)
    "~$#{rounded}/site"
  end
end
