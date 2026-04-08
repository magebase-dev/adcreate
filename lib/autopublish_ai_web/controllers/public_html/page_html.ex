defmodule AutopublishAiWeb.PublicPageHTML do
  @moduledoc "Server-rendered helper components for public and onboarding routes."

  use AutopublishAiWeb, :html
  import AutopublishAiWeb.UIIcons

  alias AutopublishAiWeb.MarketingStats
  alias AutopublishAi.Billing.Plans
  alias AutopublishAi.Themes

  @nav_links [
    %{label: "How it Works", href: "/product-tour"},
    %{label: "Pricing", href: "/pricing"},
    %{label: "Blogs + Hosting", href: "/blogs-hosting"},
    %{label: "Themes", href: "/themes"},
    %{label: "Integrations", href: "/wordpress"}
  ]

  @footer_columns [
    %{
      title: "Product",
      links: [
        %{label: "Landing", href: "/"},
        %{label: "Pricing", href: "/pricing"},
        %{label: "Product Tour", href: "/product-tour"},
        %{label: "AI Writer", href: "/ai-writer"}
      ]
    },
    %{
      title: "Use Cases",
      links: [
        %{label: "Auto Blogging", href: "/auto-blogging"},
        %{label: "YouTube to Blog", href: "/youtube-to-blog-post"},
        %{label: "AI Search Visibility", href: "/ai-search-visibility"},
        %{label: "WordPress", href: "/wordpress"}
      ]
    },
    %{
      title: "Resources",
      links: [
        %{label: "Blog", href: "/blog"},
        %{label: "Micro Tools", href: "/micro-tools"},
        %{label: "ChatGPT vs AutoPublish AI", href: "/chatgpt-vs-autopublishai"},
        %{label: "Onboarding", href: "/onboarding"}
      ]
    },
    %{
      title: "Legal",
      links: [
        %{label: "Privacy Policy", href: "/privacy-policy"},
        %{label: "Terms of Use", href: "/term-of-use"},
        %{label: "Sign In", href: "/auth"}
      ]
    }
  ]

  @marketing_pages_path Path.expand("../../../../priv/marketing_pages.json", __DIR__)
  @external_resource @marketing_pages_path
  @marketing_pages File.read!(@marketing_pages_path) |> Jason.decode!()

  @landing_integrations [
    "WordPress",
    "Shopify",
    "Ghost",
    "Google Search Console",
    "Managed blogs",
    "Custom domains"
  ]

  @redesigned_marketing_pages [
    "pricing",
    "product_tour",
    "ai_writer",
    "auto_blogging",
    "youtube_to_blog_post",
    "ai_search_visibility",
    "google_search_console",
    "wordpress",
    "shopify_ai_app",
    "blogs_hosting",
    "themes",
    "micro_tools",
    "blog_index",
    "comparison_chatgpt"
  ]

  @spec render_page(map()) :: Phoenix.LiveView.Rendered.t()
  def render_page(%{template: "landing"} = assigns) do
    ~H"""
    <% intro = landing_block!(@blocks, "feature-grid", 0) %>
    <% comparison = landing_block!(@blocks, "comparison-split") %>
    <% managed = landing_block!(@blocks, "managed-site") %>
    <% pain_points = landing_block!(@blocks, "pain-points") %>
    <% timeline = landing_block!(@blocks, "timeline") %>
    <% seo_stack = landing_block!(@blocks, "feature-grid", 1) %>
    <% testimonials = landing_block!(@blocks, "quote-grid") %>
    <% pricing = landing_block!(@blocks, "pricing-grid") %>
    <% faq = landing_block!(@blocks, "faq") %>
    <% cta = landing_block!(@blocks, "cta-lime") %>

    <div
      class={["marketing-page", "marketing-page--#{@template}", "marketing-page--landing-redesign", "type-body"]}
      data-section="public"
      data-page={@page_name}
      data-template={@template}
    >
      <header class="marketing-nav" id="marketing-nav">
        <a class="marketing-brand" href={~p"/"} aria-label="AutoPublish AI home">
          <span class="auth-card__mark" aria-hidden="true"></span>
          <span class="marketing-brand__text">
            <strong class="type-display">AutoPublish AI</strong>
            <span>Content engine</span>
          </span>
        </a>

        <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} />
        <.marketing_nav_actions class="marketing-nav__actions--desktop" />

        <details class="marketing-nav__menu">
          <summary class="marketing-nav__toggle" aria-label="Open navigation">
            <span></span>
            <span></span>
            <span></span>
          </summary>

          <div class="marketing-nav__menu-panel" id="marketing-mobile-menu">
            <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} mobile={true} />
            <.marketing_nav_actions class="marketing-nav__actions--mobile" />
          </div>
        </details>
      </header>

      <main class="marketing-main marketing-main--landing-redesign">

        <%!-- HERO: copy left, large image right — no container box --%>
        <section class="landing-section landing-section--hero" data-aos>
          <div class="landing-hero__copy">
            <span class="eyebrow type-mono"><%= @hero["eyebrow"] %></span>
            <h1 class="landing-hero__title type-display"><%= @title %></h1>
            <p class="landing-hero__body"><%= @hero["body"] %></p>

            <div class="landing-hero__actions">
              <.salad_button href={@hero_primary["href"]}>
                <%= @hero_primary["label"] %>
              </.salad_button>

              <.salad_button :if={@hero_secondary != nil} variant="secondary" href={@hero_secondary["href"]}>
                <%= @hero_secondary["label"] %>
              </.salad_button>
            </div>

            <div class="landing-hero__proof">
              <div :if={@hero_proof_pills != []} class="landing-proof-pills">
                <article :for={pill <- @hero_proof_pills} class="landing-proof-pill">
                  <strong><%= pill.value %></strong>
                  <span><%= pill.label %></span>
                </article>
              </div>

              <p :if={@hero_note != nil} class="landing-hero__note"><%= @hero_note %></p>
            </div>

            <div :if={@hero_highlights != []} class="landing-hero__highlights">
              <article :for={item <- @hero_highlights} class="landing-highlight-card">
                <div>
                  <strong><%= item.title %></strong>
                  <p><%= item.body %></p>
                </div>
              </article>
            </div>
          </div>

          <div class="landing-hero__visual">
            <img
              class="landing-img"
              src="/images/landing/Gemini_Generated_Image_yhrvqryhrvqryhrv.png"
              alt="Hero illustration showing a relaxed operator while the automated publishing system keeps running"
              loading="eager"
            />
            <article :if={@hero_visual_callout != nil} class="landing-art-shell__callout">
              <p class="landing-art-shell__eyebrow"><%= @hero_visual_callout.eyebrow %></p>
              <strong><%= @hero_visual_callout.value %></strong>
              <p><%= @hero_visual_callout.body %></p>
            </article>
          </div>
        </section>

        <%!-- PROOF BAND --%>
        <section class="landing-proof-band" data-aos data-aos-delay="80">
          <p class="landing-proof-band__caption"><%= hero_proof_caption(@page_name) %></p>

          <div class="landing-proof-band__logos" aria-label="Supported platforms">
            <span :for={label <- landing_integrations()}><%= label %></span>
          </div>
        </section>

        <%!-- FULL-WIDTH IMAGE MOMENT: blog runs itself --%>
        <section class="landing-section landing-section--image-moment" data-aos>
          <img
            class="landing-img"
            src="/images/landing/Gemini_Generated_Image_8ia7ln8ia7ln8ia7.png"
            alt="Zero effort publishing dashboard with a relaxed operator and autonomous content cards"
            loading="lazy"
          />
        </section>

        <%!-- INTRO: feature three-card grid --%>
        <section class="landing-section landing-section--intro" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= intro["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= intro["title"] %></h2>
          </header>

          <div class="landing-card-grid landing-card-grid--three">
            <article :for={{item, index} <- Enum.with_index(intro["items"])} class={["landing-feature-card", "landing-feature-card--#{rem(index, 3)}"]}>
              <p class="landing-feature-card__eyebrow"><%= item["eyebrow"] %></p>
              <h3><%= item["title"] %></h3>
              <p><%= item["body"] %></p>
            </article>
          </div>
        </section>

        <%!-- COMPARISON: header → full-width image → two text panels --%>
        <section class="landing-section landing-section--comparison" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= comparison["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= comparison["title"] %></h2>
          </header>

          <img
            class="landing-img"
            src="/images/landing/Gemini_Generated_Image_46kqya46kqya46kq.png"
            alt="Visual comparison of manual blogging versus automated publishing with AutoPublish AI"
            loading="lazy"
          />

          <div class="landing-comparison-split">
            <article class="landing-comparison-panel landing-comparison-panel--old">
              <p class="landing-comparison-panel__label"><%= comparison["old_title"] %></p>
              <ul>
                <li :for={item <- comparison["old_items"]}><%= item %></li>
              </ul>
            </article>

            <article class="landing-comparison-panel landing-comparison-panel--new">
              <p class="landing-comparison-panel__label"><%= comparison["new_title"] %></p>
              <ul>
                <li :for={item <- comparison["new_items"]}><%= item %></li>
              </ul>
            </article>
          </div>
        </section>

        <%!-- SHOWCASE: managed dark card (image full-bleed) + timeline card --%>
        <section class="landing-section landing-section--showcase" data-aos>
          <div class="landing-showcase-grid">
            <article class="landing-showcase-card landing-showcase-card--managed">
              <div class="landing-showcase-card__copy">
                <span class="eyebrow"><%= managed["eyebrow"] %></span>
                <h2 class="landing-section__title landing-section__title--left"><%= managed["title"] %></h2>
                <div class="landing-showcase-list">
                  <article :for={item <- managed["items"]} class="landing-showcase-list__item">
                    <h3><%= item["title"] %></h3>
                    <p><%= item["body"] %></p>
                  </article>
                </div>
              </div>

              <img
                class="landing-img landing-img--managed"
                src="/images/landing/Gemini_Generated_Image_5fxdmd5fxdmd5fxd.png"
                alt="Managed blog operating system running multiple client sites from one dashboard"
                loading="lazy"
              />
            </article>

            <article class="landing-showcase-card landing-showcase-card--timeline">
              <span class="eyebrow"><%= timeline["eyebrow"] %></span>
              <h3><%= timeline["title"] %></h3>

              <div class="landing-timeline-list">
                <article :for={item <- timeline["items"]} class="landing-timeline-list__item">
                  <span><%= item["step"] %></span>
                  <div>
                    <strong><%= item["title"] %></strong>
                    <p><%= item["body"] %></p>
                  </div>
                </article>
              </div>

              <img
                class="landing-img"
                src="/images/landing/Gemini_Generated_Image_moq8wqmoq8wqmoq8.png"
                alt="Workflow pipeline showing research, draft, review, and publish stages"
                loading="lazy"
              />
            </article>
          </div>
        </section>

        <%!-- PAIN: dark section, two-column — cards left, problem image right --%>
        <section class="landing-section landing-section--pain" data-aos>
          <div class="landing-pain-layout">
            <div class="landing-pain-content">
              <header class="landing-section__head landing-section__head--left landing-section__head--inverse">
                <span class="eyebrow"><%= pain_points["eyebrow"] %></span>
                <h2 class="landing-section__title landing-section__title--inverse"><%= pain_points["title"] %></h2>
              </header>

              <div class="landing-pain-grid">
                <article :for={item <- pain_points["items"]} class="landing-pain-card">
                  <h3><%= item["title"] %></h3>
                  <p><%= item["body"] %></p>
                </article>
              </div>
            </div>

            <img
              class="landing-img"
              src="/images/landing/Gemini_Generated_Image_9hc0yc9hc0yc9hc0.png"
              alt="Problem visualization showing disconnected tools, faded charts, and a stressed operator"
              loading="lazy"
            />
          </div>
        </section>

        <%!-- INTEGRATIONS --%>
        <section class="landing-section landing-section--integrations" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow">Integrations</span>
            <h2 class="landing-section__title">WordPress, Shopify, Ghost, and Google Search Console.</h2>
            <p class="landing-section__body">
              Yes — WordPress, Shopify, and Ghost are supported as publish destinations. Your primary blog runs on our managed platform; CMS connectors are an optional export layer.
            </p>
          </header>

          <div class="landing-integration-grid">
            <article :for={label <- landing_integrations()} class="landing-integration-badge">
              <span></span>
              <strong><%= label %></strong>
            </article>
          </div>
        </section>

        <%!-- DASHBOARD: header → full-width image → feature cards --%>
        <section class="landing-section landing-section--dashboard" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= seo_stack["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= seo_stack["title"] %></h2>
            <p :if={Map.get(seo_stack, "body") != nil} class="landing-section__body"><%= seo_stack["body"] %></p>
          </header>

          <img
            class="landing-img"
            src="/images/landing/Gemini_Generated_Image_ntif0tntif0tntif.png"
            alt="Full-stack SEO dashboard showing ranking data, publishing queue, and analytics"
            loading="lazy"
          />

          <div class="landing-dashboard-grid__cards">
            <article :for={item <- seo_stack["items"]} class="landing-dashboard-card">
              <p class="landing-dashboard-card__eyebrow"><%= item["eyebrow"] %></p>
              <h3><%= item["title"] %></h3>
              <p><%= item["body"] %></p>
            </article>
          </div>
        </section>

        <%!-- TESTIMONIALS: header → team image → quote cards --%>
        <section class="landing-section landing-section--testimonials" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= testimonials["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= testimonials["title"] %></h2>
          </header>

          <img
            class="landing-img"
            src="/images/landing/Gemini_Generated_Image_r1rq4r1rq4r1rq4r.png"
            alt="Team performance illustration with several operators around a shared dashboard"
            loading="lazy"
          />

          <div class="landing-quote-grid">
            <article :for={item <- testimonials["items"]} class="landing-quote-card">
              <div class="landing-quote-card__stars" aria-label="5 stars">★★★★★</div>
              <p>"<%= item["quote"] %>"</p>
              <strong><%= item["author"] %></strong>
              <span><%= item["role"] %></span>
            </article>
          </div>
        </section>

        <%!-- PRICING: header → pricing scene image → pricing grid --%>
        <section class="landing-section landing-section--pricing" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= pricing["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= pricing["title"] %></h2>
            <p :if={Map.get(pricing, "body") != nil} class="landing-section__body"><%= pricing["body"] %></p>
          </header>

          <img
            class="landing-img"
            src="/images/landing/Gemini_Generated_Image_rp60rbrp60rbrp60.png"
            alt="Per-site pricing illustration showing plan tiers and increasing site counts"
            loading="lazy"
          />

          <div class="pricing-grid landing-pricing-grid">
            <article :for={item <- pricing["items"]} class={["pricing-card", item["featured"] == true && "pricing-card--featured"]}>
              <div class="pricing-card__body">
                <%= if Map.get(item, "badge") do %>
                  <span class="pricing-card__badge"><%= item["badge"] %></span>
                <% end %>
                <p class="pricing-card__name"><%= item["name"] %></p>
                <div class="pricing-card__price">
                  <strong><%= item["price"] %></strong>
                  <span><%= Map.get(item, "price_suffix", "") %></span>
                </div>
                <%= if Map.get(item, "per_site") do %>
                  <p class="pricing-card__per-site"><%= item["per_site"] %></p>
                <% end %>
                <p class="pricing-card__note"><%= item["note"] %></p>
                <ul class="pricing-card__features">
                  <li :for={feature <- item["features"]}><%= feature %></li>
                </ul>
                <.salad_button :if={Map.get(item, "cta_label")} class="pricing-card__cta" variant={item["cta_variant"]} href={item["cta_href"]}>
                  <%= item["cta_label"] %>
                </.salad_button>
              </div>
            </article>
          </div>
        </section>

        <%!-- FAQ --%>
        <section class="landing-section landing-section--faq" data-aos>
          <header class="landing-section__head landing-section__head--center">
            <span class="eyebrow"><%= faq["eyebrow"] %></span>
            <h2 class="landing-section__title"><%= faq["title"] %></h2>
            <p :if={Map.get(faq, "body") != nil} class="landing-section__body"><%= faq["body"] %></p>
          </header>

          <div class="faq-list landing-faq-list">
            <details :for={item <- faq["items"]} class="faq-item">
              <summary>
                <span class="faq-item__q"><%= item["question"] %></span>
                <span class="faq-item__indicator" aria-hidden="true"></span>
              </summary>
              <p class="faq-item__answer"><%= item["answer"] %></p>
            </details>
          </div>
        </section>

        <%!-- CTA --%>
        <section class="landing-section landing-section--cta" data-aos>
          <article class="content-block content-block--cta-lime landing-cta-card">
            <div class="cta-lime-inner">
              <p class="cta-lime__eyebrow"><%= cta["eyebrow"] %></p>
              <h2 class="cta-lime__title"><%= cta["title"] %></h2>
              <p class="cta-lime__note"><%= cta["note"] %></p>
              <.salad_button variant="dark" href={cta["primary"]["href"]}>
                <%= cta["primary"]["label"] %>
              </.salad_button>
            </div>
          </article>
        </section>
      </main>

      <footer class="marketing-footer">
        <div class="marketing-footer__top">
          <div class="marketing-footer__brand">
            <span class="auth-card__mark" aria-hidden="true"></span>
            <div>
              <strong class="type-display">AutoPublish AI</strong>
              <p>Research, brief, draft, optimize, publish, monitor.</p>
            </div>
          </div>

          <div class="marketing-footer__social" aria-label="Social links">
            <a class="marketing-footer__social-link" href="https://twitter.com/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on X / Twitter">
              <.ui_icon name="x" class="marketing-footer__social-icon" />
            </a>
            <a class="marketing-footer__social-link" href="https://linkedin.com/company/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on LinkedIn">
              <.ui_icon name="briefcase-business" class="marketing-footer__social-icon" />
            </a>
          </div>
        </div>

        <div class="marketing-footer__columns">
          <%= for column <- @footer_columns do %>
            <nav aria-label={column.title}>
              <strong><%= column.title %></strong>
              <div>
                <%= for link <- column.links do %>
                  <a href={link.href}><%= link.label %></a>
                <% end %>
              </div>
            </nav>
          <% end %>
        </div>

        <div class="marketing-footer__bottom">
          <span>&copy; <%= Date.utc_today().year %> AutoPublish AI. All rights reserved.</span>
          <div class="marketing-footer__bottom-links">
            <a href={~p"/privacy-policy"}>Privacy</a>
            <a href={~p"/term-of-use"}>Terms</a>
          </div>
        </div>
      </footer>
    </div>
    """
  end

  @spec render_page(map()) :: Phoenix.LiveView.Rendered.t()
  def render_page(%{page_name: page_name} = assigns)
      when page_name in @redesigned_marketing_pages do
    ~H"""
    <div
      class={[
        "marketing-page",
        "marketing-page--#{@template}",
        "marketing-page--landing-redesign",
        "type-body"
      ]}
      data-section="public"
      data-page={@page_name}
      data-template={@template}
    >
      <header class="marketing-nav" id="marketing-nav">
        <a class="marketing-brand" href={~p"/"} aria-label="AutoPublish AI home">
          <span class="auth-card__mark" aria-hidden="true"></span>
          <span class="marketing-brand__text">
            <strong class="type-display">AutoPublish AI</strong>
            <span>Content engine</span>
          </span>
        </a>

        <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} />
        <.marketing_nav_actions class="marketing-nav__actions--desktop" />

        <details class="marketing-nav__menu">
          <summary class="marketing-nav__toggle" aria-label="Open navigation">
            <span></span>
            <span></span>
            <span></span>
          </summary>

          <div class="marketing-nav__menu-panel" id="marketing-mobile-menu">
            <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} mobile={true} />
            <.marketing_nav_actions class="marketing-nav__actions--mobile" />
          </div>
        </details>
      </header>

      <main class="marketing-main marketing-main--landing-redesign">
        <section class="landing-section landing-section--hero" data-aos>
          <div class="landing-hero__copy">
            <span class="eyebrow type-mono"><%= @hero["eyebrow"] %></span>
            <h1 class="landing-hero__title type-display"><%= @title %></h1>
            <p class="landing-hero__body"><%= @hero["body"] %></p>

            <div class="landing-hero__actions">
              <.salad_button href={@hero_primary["href"]}>
                <%= @hero_primary["label"] %>
              </.salad_button>

              <.salad_button :if={@hero_secondary != nil} variant="secondary" href={@hero_secondary["href"]}>
                <%= @hero_secondary["label"] %>
              </.salad_button>
            </div>

            <div :if={@hero_note != nil or @hero_proof_caption != nil or @hero_outcomes != []} class="landing-hero__proof">
              <p :if={@hero_note != nil} class="landing-hero__note"><%= @hero_note %></p>
              <p :if={@hero_proof_caption != nil} class="landing-proof-band__caption"><%= @hero_proof_caption %></p>

              <div :if={@hero_outcomes != []} class="hero-outcome-strip">
                <article :for={item <- @hero_outcomes} class="hero-outcome-card">
                  <span class="hero-outcome-card__label"><%= item.label %></span>
                  <strong class="hero-outcome-card__value"><%= item.value %></strong>
                  <span class="hero-outcome-card__trend"><%= item.trend %></span>
                  <p class="hero-outcome-card__note"><%= item.note %></p>
                </article>
              </div>
            </div>

            <div :if={@hero_highlights != []} class="landing-hero__highlights">
              <article :for={item <- @hero_highlights} class="landing-highlight-card">
                <div>
                  <strong><%= item.title %></strong>
                  <p><%= item.body %></p>
                </div>
              </article>
            </div>
          </div>

          <div class="landing-hero__visual">
            <.marketing_visual visual={@visual} callout={@hero_visual_callout} />
          </div>
        </section>

        <%= for {block, index} <- Enum.with_index(@blocks) do %>
          <.marketing_block block={block} aos_delay={rem(index, 4) * 80} redesign={true} />
        <% end %>
      </main>

      <footer class="marketing-footer">
        <div class="marketing-footer__top">
          <div class="marketing-footer__brand">
            <span class="auth-card__mark" aria-hidden="true"></span>
            <div>
              <strong class="type-display">AutoPublish AI</strong>
              <p>Research, brief, draft, optimize, publish, monitor.</p>
            </div>
          </div>

          <div class="marketing-footer__social" aria-label="Social links">
            <a class="marketing-footer__social-link" href="https://twitter.com/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on X / Twitter">
              <.ui_icon name="x" class="marketing-footer__social-icon" />
            </a>
            <a class="marketing-footer__social-link" href="https://linkedin.com/company/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on LinkedIn">
              <.ui_icon name="briefcase-business" class="marketing-footer__social-icon" />
            </a>
          </div>
        </div>

        <div class="marketing-footer__columns">
          <%= for column <- @footer_columns do %>
            <nav aria-label={column.title}>
              <strong><%= column.title %></strong>
              <div>
                <%= for link <- column.links do %>
                  <a href={link.href}><%= link.label %></a>
                <% end %>
              </div>
            </nav>
          <% end %>
        </div>

        <div class="marketing-footer__bottom">
          <span>&copy; <%= Date.utc_today().year %> AutoPublish AI. All rights reserved.</span>
          <div class="marketing-footer__bottom-links">
            <a href={~p"/privacy-policy"}>Privacy</a>
            <a href={~p"/term-of-use"}>Terms</a>
          </div>
        </div>
      </footer>
    </div>
    """
  end

  @spec render_page(map()) :: Phoenix.LiveView.Rendered.t()
  def render_page(assigns) do
    ~H"""
    <div
      class={["marketing-page", "marketing-page--#{@template}", "type-body"]}
      data-section="public"
      data-page={@page_name}
      data-template={@template}
    >
      <header class="marketing-nav" id="marketing-nav">
        <a class="marketing-brand" href={~p"/"} aria-label="AutoPublish AI home">
          <span class="auth-card__mark" aria-hidden="true"></span>
          <span class="marketing-brand__text">
            <strong class="type-display">AutoPublish AI</strong>
            <span>Content engine</span>
          </span>
        </a>

        <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} />
        <.marketing_nav_actions class="marketing-nav__actions--desktop" />

        <details class="marketing-nav__menu">
          <summary class="marketing-nav__toggle" aria-label="Open navigation">
            <span></span>
            <span></span>
            <span></span>
          </summary>

          <div class="marketing-nav__menu-panel" id="marketing-mobile-menu">
            <.marketing_nav_links nav_links={@nav_links} page_name={@page_name} mobile={true} />
            <.marketing_nav_actions class="marketing-nav__actions--mobile" />
          </div>
        </details>
      </header>

      <main class="marketing-main">
        <section class="hero" data-aos>
          <div class="hero__content">
            <span class="eyebrow type-mono"><%= @hero["eyebrow"] %></span>
            <h1 class="hero__title type-display"><%= @title %></h1>
            <p class="hero__body"><%= @hero["body"] %></p>

            <div class="hero__actions">
              <.salad_button href={@hero_primary["href"]}>
                <%= @hero_primary["label"] %>
              </.salad_button>

              <.salad_button :if={@hero_secondary != nil} variant="secondary" href={@hero_secondary["href"]}>
                <%= @hero_secondary["label"] %>
              </.salad_button>
            </div>

            <div :if={@hero_note != nil} class="hero__note-row">
              <div :if={@page_name == "landing" and @hero_proof_pills != []} class="hero-proof-pills">
                <article :for={pill <- @hero_proof_pills} class="hero-proof-pill">
                  <strong><%= pill.value %></strong>
                  <span><%= pill.label %></span>
                </article>
              </div>

              <p class="hero__note"><%= @hero_note %></p>
            </div>

            <div :if={@hero_highlights != []} class="hero__signal-grid">
              <article :for={item <- @hero_highlights} class="hero-signal">
                <span class="hero-signal__icon-wrap">
                  <.ui_icon name={item.icon} class="hero-signal__icon" />
                </span>

                <div class="hero-signal__copy">
                  <strong><%= item.title %></strong>
                  <span><%= item.body %></span>
                </div>
              </article>
            </div>

          </div>

          <.marketing_visual visual={@visual} callout={@hero_visual_callout} />
        </section>

        <hr class="marketing-separator" />

        <%= for {block, index} <- Enum.with_index(@blocks) do %>
          <.marketing_block block={block} aos_delay={rem(index, 4) * 80} />
        <% end %>
      </main>

      <footer class="marketing-footer">
        <div class="marketing-footer__top">
          <div class="marketing-footer__brand">
            <span class="auth-card__mark" aria-hidden="true"></span>
            <div>
              <strong class="type-display">AutoPublish AI</strong>
              <p>Research, brief, draft, optimize, publish, monitor.</p>
            </div>
          </div>

          <div class="marketing-footer__social" aria-label="Social links">
            <a class="marketing-footer__social-link" href="https://twitter.com/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on X / Twitter">
              <.ui_icon name="x" class="marketing-footer__social-icon" />
            </a>
            <a class="marketing-footer__social-link" href="https://linkedin.com/company/autopublishai" target="_blank" rel="noopener noreferrer" aria-label="AutoPublish AI on LinkedIn">
              <.ui_icon name="briefcase-business" class="marketing-footer__social-icon" />
            </a>
          </div>
        </div>

        <div class="marketing-footer__columns">
          <%= for column <- @footer_columns do %>
            <nav aria-label={column.title}>
              <strong><%= column.title %></strong>
              <div>
                <%= for link <- column.links do %>
                  <a href={link.href}><%= link.label %></a>
                <% end %>
              </div>
            </nav>
          <% end %>
        </div>

        <div class="marketing-footer__bottom">
          <span>&copy; <%= Date.utc_today().year %> AutoPublish AI. All rights reserved.</span>
          <div class="marketing-footer__bottom-links">
            <a href={~p"/privacy-policy"}>Privacy</a>
            <a href={~p"/term-of-use"}>Terms</a>
          </div>
        </div>
      </footer>
    </div>
    """
  end

  attr :nav_links, :list, required: true
  attr :page_name, :string, required: true
  attr :mobile, :boolean, default: false

  def marketing_nav_links(assigns) do
    ~H"""
    <nav
      class={["marketing-nav__links", @mobile && "marketing-nav__links--mobile"]}
      aria-label={if @mobile, do: "Mobile primary", else: "Primary"}
    >
      <%= for link <- @nav_links do %>
        <a
          class={["marketing-nav__link", nav_link_active?(@page_name, link.href) && "marketing-nav__link--active"]}
          href={link.href}
          aria-current={if nav_link_active?(@page_name, link.href), do: "page"}
        >{link.label}</a>
      <% end %>
    </nav>
    """
  end

  attr :class, :any, default: nil

  def marketing_nav_actions(assigns) do
    ~H"""
    <div class={["marketing-nav__actions", @class]}>
      <.salad_button variant="ghost" href={~p"/auth"}>Log in</.salad_button>
      <.salad_button href={~p"/auth?mode=register"} class="salad-button--cta-pill" pill={true}>Start Free &mdash; No Card</.salad_button>
    </div>
    """
  end

  attr :visual, :map, required: true
  attr :callout, :map, default: nil

  def marketing_visual(assigns) do
    ~H"""
    <div class={"hero__visual hero__visual--#{@visual["kind"]}"}>
      <div class="hero__visual-frame">
        <%= case @visual["kind"] do %>
          <% "app-preview" -> %>
            <img class="hero-app-img" src={@visual["image_src"]} alt={@visual["image_alt"]} loading="eager"/>

          <% "illustration" -> %>
            <%= if Map.get(@visual, "mobile_image_src") != nil do %>
              <picture>
                <source media="(max-width: 720px)" srcset={@visual["mobile_image_src"]} />
                <img class="hero-illustration-img" src={@visual["image_src"]} alt={@visual["image_alt"]} loading="eager"/>
              </picture>
            <% else %>
              <img class="hero-illustration-img" src={@visual["image_src"]} alt={@visual["image_alt"]} loading="eager"/>
            <% end %>

          <% _ -> %>
        <div class="visual-window">
          <div class="visual-window__bar">
            <span></span>
            <span></span>
            <span></span>
          </div>

          <div class="visual-window__body">
            <%= case @visual["kind"] do %>
              <% "dashboard" -> %>
                <div class="visual-window__body--dashboard">
                  <div class="metric-strip">
                    <%= for card <- @visual["cards"] do %>
                      <article class="metric-card">
                        <strong><%= card["value"] %></strong>
                        <span><%= card["label"] %></span>
                      </article>
                    <% end %>
                  </div>

                  <div class="workflow-stack">
                    <%= for {item, index} <- Enum.with_index(@visual["stack"]) do %>
                      <article class="workflow-step">
                        <span class="workflow-step__index"><%= String.pad_leading(Integer.to_string(index + 1), 2, "0") %></span>
                        <div>
                          <h2><%= item["title"] %></h2>
                          <p><%= item["body"] %></p>
                        </div>
                      </article>
                    <% end %>
                  </div>
                </div>

              <% "table" -> %>
                <div class="comparison-table comparison-table--visual">
                  <%= for row <- @visual["rows"] do %>
                    <div class="comparison-table__row comparison-table__row--visual">
                      <span><%= row["label"] %></span>
                      <strong><%= row["left"] %></strong>
                      <span><%= row["right"] %></span>
                    </div>
                  <% end %>
                </div>

              <% "workflow" -> %>
                <div class="workflow-rail workflow-rail--visual">
                  <%= for step <- @visual["steps"] do %>
                    <article class="workflow-step workflow-step--rail">
                      <span class="workflow-step__index"><%= step["step"] %></span>
                      <div>
                        <h2><%= step["title"] %></h2>
                        <p><%= step["body"] %></p>
                      </div>
                    </article>
                  <% end %>
                </div>

              <% "stack" -> %>
                <div class="stack-visual">
                  <%= for {card, index} <- Enum.with_index(@visual["cards"]) do %>
                    <article class={[
                      "surface-card",
                      "stack-card",
                      if(index == 1, do: "stack-card--featured", else: "stack-card--default")
                    ]}>
                      <p class="surface-card__eyebrow"><%= String.pad_leading(Integer.to_string(index + 1), 2, "0") %></p>
                      <h2><%= card["title"] %></h2>
                      <p><%= card["body"] %></p>
                    </article>
                  <% end %>
                </div>

              <% "grid" -> %>
                <div class="surface-grid surface-grid--visual">
                  <%= for card <- @visual["cards"] do %>
                    <article class="surface-card">
                      <div class="surface-card__body">
                        <p class="surface-card__eyebrow"><%= card["meta"] %></p>
                        <h2><%= card["title"] %></h2>
                        <p><%= card["body"] %></p>
                      </div>
                    </article>
                  <% end %>
                </div>

              <% "paper" -> %>
                <article class="paper-visual">
                  <%= for {section, index} <- Enum.with_index(@visual["sections"]) do %>
                    <section data-aos data-aos-delay={Integer.to_string(rem(index, 4) * 80)}>
                      <p class="surface-card__eyebrow"><%= section["title"] %></p>
                      <p><%= section["body"] %></p>
                    </section>
                  <% end %>
                </article>
            <% end %>
          </div>
        </div>
        <% end %>
      </div>

      <article :if={@callout != nil} class="hero-visual-card">
        <p class="hero-visual-card__eyebrow"><%= @callout.eyebrow %></p>
        <strong><%= @callout.value %></strong>
        <p><%= @callout.body %></p>
      </article>
    </div>
    """
  end

  attr :block, :map, required: true
  attr :aos_delay, :integer, default: 0
  attr :redesign, :boolean, default: false

  def marketing_block(assigns) do
    ~H"""
    <section
      class={[
        "content-block",
        "content-block--#{@block["type"]}",
        @redesign && "landing-content-block",
        @redesign && @block["type"] == "cta-lime" && "landing-cta-card"
      ]}
      data-aos
      data-aos-delay={if @aos_delay > 0, do: Integer.to_string(@aos_delay)}
    >
      <header
        :if={@block["type"] != "cta-lime"}
        class={[
          "section-head",
          @redesign && "landing-section__head",
          @redesign && "landing-section__head--center"
        ]}
      >
        <span class="eyebrow"><%= @block["eyebrow"] %></span>
        <h2 class={["section-title", @redesign && "landing-section__title"]}><%= @block["title"] %></h2>
        <p :if={Map.get(@block, "body") != nil} class={["section-body", @redesign && "landing-section__body"]}><%= @block["body"] %></p>
      </header>

      <%= case @block["type"] do %>
        <% "stats" -> %>
          <div class="stat-grid">
            <%= for item <- @block["items"] do %>
              <article class="surface-card surface-card--stat">
                <div class="surface-card__body surface-card__body--stat">
                  <strong><%= item["value"] %></strong>
                  <span><%= item["label"] %></span>
                </div>
              </article>
            <% end %>
          </div>

        <% "timeline" -> %>
          <div class="timeline">
            <%= for item <- @block["items"] do %>
              <article class="timeline-item">
                <div class="timeline-item__step"><%= item["step"] %></div>
                <div>
                  <h3><%= item["title"] %></h3>
                  <p><%= item["body"] %></p>
                </div>
              </article>
            <% end %>
          </div>

        <% "feature-grid" -> %>
          <div class="surface-grid">
            <%= for item <- @block["items"] do %>
              <article class="surface-card">
                <div class="surface-card__body">
                  <.ui_icon :if={Map.get(item, "icon") != nil} name={item["icon"]} class="surface-card__icon" />
                  <p class="surface-card__eyebrow"><%= item["eyebrow"] %></p>
                  <h3><%= item["title"] %></h3>
                  <p><%= item["body"] %></p>
                </div>
              </article>
            <% end %>
          </div>

        <% "theme-showcase" -> %>
          <div class="theme-showcase">
            <%= for theme <- Themes.demo_site_cards() do %>
              <article class={["theme-showcase__card", "public-pages__theme-card"]} style={"--theme-accent: #{theme.preview_color}"}>
                <div class="theme-showcase__swatch" aria-hidden="true">
                  <span></span>
                  <span></span>
                  <span></span>
                </div>

                <div class="theme-showcase__copy">
                  <div class="theme-showcase__header">
                    <span class="theme-showcase__badge"><%= String.capitalize(theme.tier) %> theme</span>
                    <div class="theme-showcase__demo-meta">
                      <strong><%= theme.demo_site_name %></strong>
                      <span><%= theme.demo_domain %></span>
                    </div>
                  </div>

                  <div class="theme-showcase__demo-story">
                    <h3><%= theme.name %></h3>
                    <p><%= theme.description %></p>
                    <p class="theme-showcase__headline"><%= theme.demo_headline %></p>
                    <p><%= theme.demo_summary %></p>
                  </div>

                  <div class="theme-showcase__actions">
                    <.salad_button variant="secondary" href={theme.demo_url}>View demo</.salad_button>
                    <.salad_button variant="ghost" href={~p"/auth"}>Start with this theme</.salad_button>
                  </div>
                </div>
              </article>
            <% end %>
          </div>

        <% "pricing-grid" -> %>
          <div class="pricing-grid">
            <%= for item <- @block["items"] do %>
              <article class={"pricing-card" <> if(item["featured"] == true, do: " pricing-card--featured", else: "")}>
                <div class="pricing-card__body">
                  <%= if Map.get(item, "badge") do %>
                    <span class="pricing-card__badge"><%= item["badge"] %></span>
                  <% end %>
                  <p class="pricing-card__name"><%= item["name"] %></p>
                  <div class="pricing-card__price">
                    <strong><%= item["price"] %></strong>
                    <span><%= Map.get(item, "price_suffix", "") %></span>
                  </div>
                  <%= if Map.get(item, "per_site") do %>
                    <p class="pricing-card__per-site"><%= item["per_site"] %></p>
                  <% end %>
                  <p class="pricing-card__note"><%= item["note"] %></p>
                  <ul class="pricing-card__features">
                    <%= for feature <- item["features"] do %>
                      <li><%= feature %></li>
                    <% end %>
                  </ul>
                  <%= if Map.get(item, "cta_label") do %>
                    <.salad_button
                      class="pricing-card__cta"
                      variant={item["cta_variant"]}
                      href={item["cta_href"]}
                    >
                      <%= item["cta_label"] %>
                    </.salad_button>
                  <% end %>
                </div>
              </article>
            <% end %>
          </div>

        <% "comparison" -> %>
          <div class="comparison-table">
            <div class="comparison-table__head">
              <span></span>
              <span>AutoPublish AI</span>
              <span>ChatGPT</span>
            </div>
            <%= for row <- @block["rows"] do %>
              <div class="comparison-table__row">
                <strong><%= row["label"] %></strong>
                <span><%= row["autopublish"] %></span>
                <span><%= row["chatgpt"] %></span>
              </div>
            <% end %>
          </div>

        <% "article-grid" -> %>
          <div class="surface-grid surface-grid--articles">
            <%= for item <- @block["items"] do %>
              <%= if Map.get(item, "href") do %>
                <a class="article-card article-card--link" href={item["href"]}>
                  <div class="article-card__body">
                    <p class="surface-card__eyebrow"><%= item["category"] %></p>
                    <h3><%= item["title"] %></h3>
                    <p><%= item["body"] %></p>
                    <span><%= item["meta"] %></span>
                  </div>
                </a>
              <% else %>
                <article class="article-card">
                  <div class="article-card__body">
                    <p class="surface-card__eyebrow"><%= item["category"] %></p>
                    <h3><%= item["title"] %></h3>
                    <p><%= item["body"] %></p>
                    <span><%= item["meta"] %></span>
                  </div>
                </article>
              <% end %>
            <% end %>
          </div>

        <% "article" -> %>
          <article class="article-layout">
            <div class="article-layout__body">
              <%= for section <- @block["sections"] do %>
                <article class="article-section">
                  <div class="article-section__body">
                    <h3><%= section["title"] %></h3>
                    <p><%= section["body"] %></p>
                  </div>
                </article>
              <% end %>
            </div>

            <aside class="article-layout__aside">
              <article class="surface-card surface-card--aside">
                <div class="surface-card__body">
                  <p class="surface-card__eyebrow">Article frame</p>
                  <p><%= @block["body"] %></p>
                </div>
              </article>
            </aside>
          </article>

        <% "faq" -> %>
          <div class="faq-list">
            <%= for {item, _index} <- Enum.with_index(@block["items"], 1) do %>
              <details class="faq-item">
                <summary>
                  <span class="faq-item__q"><%= item["question"] %></span>
                  <span class="faq-item__indicator" aria-hidden="true"></span>
                </summary>
                <p class="faq-item__answer"><%= item["answer"] %></p>
              </details>
            <% end %>
          </div>

        <% "cta" -> %>
          <article class="cta-banner">
            <div class="cta-banner__copy">
              <p class="surface-card__eyebrow"><%= @block["eyebrow"] %></p>
              <h3><%= @block["title"] %></h3>
              <p><%= @block["body"] %></p>
            </div>

            <div class="cta-banner__actions">
              <.salad_button href={@block["primary"]["href"]}>
                <%= @block["primary"]["label"] %>
              </.salad_button>

              <.salad_button :if={Map.get(@block, "secondary") != nil} variant="secondary" href={@block["secondary"]["href"]}>
                <%= @block["secondary"]["label"] %>
              </.salad_button>
            </div>
          </article>

        <% "legal" -> %>
          <article class="legal-card">
            <div class="legal-card__body">
              <%= for {section, index} <- Enum.with_index(@block["sections"]) do %>
                <section class="legal-card__section" data-aos data-aos-delay={Integer.to_string(rem(index, 4) * 80)}>
                  <h3><%= section["title"] %></h3>
                  <p><%= section["body"] %></p>
                </section>
              <% end %>
            </div>
          </article>

        <% "sign-in" -> %>
          <article class="auth-card">
            <div class="auth-card__body">
              <div class="auth-card__actions">
                <.salad_button href={~p"/auth"}>Continue with email</.salad_button>
                <.salad_button variant="secondary" href={~p"/auth"}>Google or Shopify</.salad_button>
              </div>

              <div class="auth-bullet-grid">
                <%= for bullet <- @block["bullets"] do %>
                  <article>
                    <h3><%= bullet["title"] %></h3>
                    <p><%= bullet["body"] %></p>
                  </article>
                <% end %>
              </div>
            </div>
          </article>

        <% "tool-grid" -> %>
          <div class="surface-grid surface-grid--tools">
            <%= for item <- @block["items"] do %>
              <article class="surface-card surface-card--tool">
                <div class="surface-card__body">
                  <p class="surface-card__eyebrow"><%= item["meta"] %></p>
                  <h3><%= item["title"] %></h3>
                  <p><%= item["body"] %></p>
                </div>
              </article>
            <% end %>
          </div>

        <% "quote-grid" -> %>
          <div class="surface-grid surface-grid--quotes">
            <%= for item <- @block["items"] do %>
              <article class="quote-card">
                <div class="quote-card__body">                  <div class="quote-card__stars" aria-label="5 stars">★★★★★</div>                  <p>“<%= item["quote"] %>”</p>
                  <strong><%= item["author"] %></strong>
                  <span><%= item["role"] %></span>
                </div>
              </article>
            <% end %>
          </div>

        <% "story-snapshot" -> %>
          <article class="story-snapshot">
            <div class="story-snapshot__intro">
              <blockquote :if={Map.get(@block, "quote") != nil} class="story-snapshot__quote">
                “<%= @block["quote"] %>”
              </blockquote>

              <div class="story-snapshot__person">
                <strong><%= @block["person"] %></strong>
                <span><%= @block["company"] %></span>
              </div>
            </div>

            <div :if={Map.get(@block, "metrics", []) != []} class="story-snapshot__metrics">
              <article :for={metric <- @block["metrics"]} class="story-snapshot__metric">
                <p class="story-snapshot__metric-label"><%= metric["label"] %></p>
                <strong class="story-snapshot__metric-value"><%= metric["value"] %></strong>
                <p class="story-snapshot__metric-note"><%= metric["note"] %></p>
              </article>
            </div>

            <div class="story-snapshot__panels">
              <article class="story-snapshot__panel story-snapshot__panel--before">
                <h3><%= @block["before"]["label"] %></h3>
                <ul>
                  <li :for={item <- @block["before"]["items"]}><%= item %></li>
                </ul>
              </article>

              <article class="story-snapshot__panel story-snapshot__panel--after">
                <h3><%= @block["after"]["label"] %></h3>
                <ul>
                  <li :for={item <- @block["after"]["items"]}><%= item %></li>
                </ul>
              </article>
            </div>
          </article>
        <% "comparison-split" -> %>
          <div class="comparison-split">
            <div class="comparison-split__panel comparison-split__panel--old">
              <h4><%= @block["old_title"] %></h4>
              <ul>
                <%= for item <- @block["old_items"] do %>
                  <li><%= item %></li>
                <% end %>
              </ul>
            </div>
            <div class="comparison-split__panel comparison-split__panel--new">
              <h4><%= @block["new_title"] %></h4>
              <ul>
                <%= for item <- @block["new_items"] do %>
                  <li><%= item %></li>
                <% end %>
              </ul>
            </div>
          </div>

        <% "managed-site" -> %>
          <div class="managed-site-grid">
            <%= for item <- @block["items"] do %>
              <article class="managed-site-card">
                <h3><%= item["title"] %></h3>
                <p><%= item["body"] %></p>
              </article>
            <% end %>
          </div>

        <% "pain-points" -> %>
          <div class="pain-points-grid">
            <%= for item <- @block["items"] do %>
              <article class="pain-point-card">
                <span class="pain-point-card__icon">
                  <.ui_icon name={item["icon"]} class="pain-point-card__icon-mark" />
                </span>
                <h3><%= item["title"] %></h3>
                <p><%= item["body"] %></p>
              </article>
            <% end %>
          </div>

        <% "plan-comparison" -> %>
          <div class="plan-cmp">
            <div class="plan-cmp__head">
              <div class="plan-cmp__label-col"></div>
              <%= for col <- @block["columns"] do %>
                <div class={["plan-cmp__col-head", Map.get(col, "highlight") && "plan-cmp__col-head--featured"]}>
                  <span class="plan-cmp__col-name"><%= col["name"] %></span>
                  <span class="plan-cmp__col-price"><%= col["price"] %></span>
                  <.salad_button class="plan-cmp__col-cta" variant={col["cta_variant"]} href={col["cta_href"]}>
                    <%= col["cta_label"] %>
                  </.salad_button>
                </div>
              <% end %>
            </div>
            <%= for category <- @block["categories"] do %>
              <div class="plan-cmp__category-head">
                <span><%= category["name"] %></span>
              </div>
              <%= for row <- category["rows"] do %>
                <div class="plan-cmp__row">
                  <div class="plan-cmp__row-label"><%= row["feature"] %></div>
                  <%= for {value, col} <- Enum.zip(row["values"], @block["columns"]) do %>
                    <div class={["plan-cmp__cell", value == "✓" && "plan-cmp__cell--yes", value == "✗" && "plan-cmp__cell--no", Map.get(col, "highlight") && "plan-cmp__cell--featured"]}>
                      <%= value %>
                    </div>
                  <% end %>
                </div>
              <% end %>
            <% end %>
          </div>

        <% "competitor-comparison" -> %>
          <div class="comp-cmp">
            <div class="comp-cmp__head">
              <div class="comp-cmp__label-col"></div>
              <%= for col <- @block["columns"] do %>
                <div class={["comp-cmp__col-head", Map.get(col, "highlight") && "comp-cmp__col-head--us"]}>
                  <span class="comp-cmp__col-name"><%= col["name"] %></span>
                  <%= if Map.get(col, "highlight") do %>
                    <span class="comp-cmp__col-us-badge">Our platform</span>
                  <% end %>
                </div>
              <% end %>
            </div>
            <%= for category <- @block["categories"] do %>
              <div class="comp-cmp__category-head">
                <span><%= category["name"] %></span>
              </div>
              <%= for row <- category["rows"] do %>
                <div class="comp-cmp__row">
                  <div class="comp-cmp__row-label"><%= row["feature"] %></div>
                  <%= for {value, col} <- Enum.zip(row["values"], @block["columns"]) do %>
                    <div class={["comp-cmp__cell", (value == "✓" or String.starts_with?(value, "✓")) && "comp-cmp__cell--yes", value == "✗" && "comp-cmp__cell--no", Map.get(col, "highlight") && "comp-cmp__cell--us"]}>
                      <%= value %>
                    </div>
                  <% end %>
                </div>
              <% end %>
            <% end %>
            <%= if Map.get(@block, "footnote") do %>
              <p class="comp-cmp__footnote"><%= @block["footnote"] %></p>
            <% end %>
          </div>

        <% "cta-lime" -> %>
          <img class="cta-lime-bg" src="/images/cta-burst.svg" alt="" aria-hidden="true"/>
          <div class="cta-lime-inner">
            <p class="cta-lime__eyebrow"><%= @block["eyebrow"] %></p>
            <h2 class="cta-lime__title"><%= @block["title"] %></h2>
            <p class="cta-lime__note"><%= @block["note"] %></p>
            <.salad_button variant="dark" href={@block["primary"]["href"]}>
              <%= @block["primary"]["label"] %>
            </.salad_button>
          </div>      <% end %>
    </section>
    """
  end

  @spec build_assigns(atom(), map()) :: map()
  def build_assigns(action, params) do
    page_name = to_string(action)
    stats = MarketingStats.fetch()

    page_data =
      @marketing_pages
      |> Map.fetch!(page_name)
      |> apply_marketing_stats(page_name, stats)

    hero = Map.get(page_data, "hero", %{})
    template = Map.fetch!(page_data, "template")
    title = page_title(action, params, hero["title"])
    hero = Map.put(hero, "title", title)
    subtitle = Map.get(hero, "body", "")
    description = Map.get(hero, "note") || subtitle

    %{
      page: action,
      page_name: page_name,
      page_data: page_data,
      template: template,
      title: title,
      subtitle: subtitle,
      hero: hero,
      hero_primary: Map.fetch!(hero, "primary"),
      hero_secondary: Map.get(hero, "secondary"),
      hero_note: Map.get(hero, "note"),
      hero_proof_pills: MarketingStats.hero_proof_pills(stats),
      hero_outcomes: hero_outcomes(page_name, stats),
      hero_proof_caption: hero_proof_caption(page_name),
      hero_avatar_badge: MarketingStats.hero_avatar_badge(stats),
      hero_highlights: hero_highlights(page_name),
      hero_visual_callout: hero_visual_callout(page_name),
      visual: Map.get(page_data, "visual", %{}),
      blocks: Map.get(page_data, "blocks", []),
      nav_links: @nav_links,
      footer_columns: @footer_columns,
      page_title: "#{title} · AutoPublish AI",
      page_description: description,
      route_params: params
    }
  end

  @spec page_title(atom(), map(), String.t() | nil) :: String.t()
  defp page_title(:blog_post, params, _hero_title) do
    titleize_slug(Map.fetch!(params, "slug"))
  end

  defp page_title(:micro_tool_detail, params, _hero_title) do
    titleize_slug(Map.fetch!(params, "slug"))
  end

  defp page_title(_action, _params, hero_title) when is_binary(hero_title), do: hero_title

  defp page_title(_action, _params, _hero_title), do: "AutoPublish AI"

  @spec apply_marketing_stats(map(), String.t(), MarketingStats.t()) :: map()
  defp apply_marketing_stats(page_data, page_name, stats) do
    page_data
    |> apply_live_stats(page_name, stats)
    |> apply_pricing_contract(page_name)
    |> apply_mobile_visual(page_name)
  end

  @spec apply_live_stats(map(), String.t(), MarketingStats.t()) :: map()
  defp apply_live_stats(page_data, "landing", stats) do
    page_data
    |> put_in(["hero", "note"], MarketingStats.hero_social_proof(stats))
    |> replace_blocks(&(&1["type"] == "cta-lime"), fn block ->
      Map.put(block, "note", MarketingStats.landing_cta_note(stats))
    end)
  end

  defp apply_live_stats(page_data, _page_name, _stats), do: page_data

  @spec apply_pricing_contract(map(), String.t()) :: map()
  defp apply_pricing_contract(page_data, "landing") do
    page_data
    |> replace_blocks(&(&1["type"] == "pricing-grid"), fn block ->
      Map.put(block, "items", deep_stringify_keys(Plans.marketing_plan_cards()))
    end)
    |> replace_blocks(&(&1["type"] == "faq"), fn block ->
      Map.put(block, "items", deep_stringify_keys(Plans.pricing_faq_items()))
    end)
  end

  defp apply_pricing_contract(page_data, "pricing") do
    comparison = Plans.plan_comparison()
    competitor = Plans.competitor_comparison()

    page_data
    |> update_in(["hero"], fn hero ->
      hero
      |> Map.put("body", Plans.pricing_hero_body())
      |> Map.put("note", Plans.pricing_hero_note())
    end)
    |> replace_blocks(&(&1["type"] == "stats"), fn _block ->
      deep_stringify_keys(Plans.agency_economics_story())
    end)
    |> replace_blocks(&(&1["type"] == "pricing-grid"), fn block ->
      Map.put(block, "items", deep_stringify_keys(Plans.marketing_plan_cards()))
    end)
    |> replace_blocks(&(&1["type"] == "plan-comparison"), fn block ->
      block
      |> Map.put("columns", deep_stringify_keys(comparison.columns))
      |> Map.put("categories", deep_stringify_keys(comparison.categories))
    end)
    |> replace_blocks(&(&1["type"] == "competitor-comparison"), fn block ->
      block
      |> Map.put("columns", deep_stringify_keys(competitor.columns))
      |> Map.put("categories", deep_stringify_keys(competitor.categories))
      |> Map.put("footnote", competitor.footnote)
    end)
    |> replace_blocks(&(&1["type"] == "faq"), fn block ->
      Map.put(block, "items", deep_stringify_keys(Plans.pricing_faq_items()))
    end)
  end

  defp apply_pricing_contract(page_data, _page_name), do: page_data

  @spec replace_blocks(map(), (map() -> boolean()), (map() -> map())) :: map()
  defp replace_blocks(page_data, predicate, updater) do
    update_in(page_data, ["blocks"], fn blocks ->
      Enum.map(blocks, fn block ->
        if predicate.(block), do: updater.(block), else: block
      end)
    end)
  end

  @spec deep_stringify_keys(term()) :: term()
  defp deep_stringify_keys(value) when is_list(value), do: Enum.map(value, &deep_stringify_keys/1)

  defp deep_stringify_keys(%{} = value) do
    Map.new(value, fn {key, nested_value} ->
      {to_string(key), deep_stringify_keys(nested_value)}
    end)
  end

  defp deep_stringify_keys(value), do: value

  @spec apply_mobile_visual(map(), String.t()) :: map()
  defp apply_mobile_visual(page_data, page_name) do
    case marketing_mobile_illustration(page_name) do
      nil ->
        page_data

      mobile_image_src ->
        put_in(page_data, ["visual", "mobile_image_src"], mobile_image_src)
    end
  end

  @spec marketing_mobile_illustration(String.t()) :: String.t() | nil
  defp marketing_mobile_illustration("landing"), do: "/images/illu-landing-hero-mobile.svg"
  defp marketing_mobile_illustration("pricing"), do: "/images/illu-pricing-mobile.svg"
  defp marketing_mobile_illustration("product_tour"), do: "/images/illu-product-tour-mobile.svg"
  defp marketing_mobile_illustration("wordpress"), do: "/images/illu-wordpress-mobile.svg"
  defp marketing_mobile_illustration("shopify_ai_app"), do: "/images/illu-shopify-mobile.svg"

  defp marketing_mobile_illustration("youtube_to_blog_post"),
    do: "/images/illu-youtube-mobile.svg"

  defp marketing_mobile_illustration(_page_name), do: nil

  @spec hero_outcomes(String.t(), MarketingStats.t()) :: [map()]
  defp hero_outcomes("landing", _stats), do: []
  defp hero_outcomes("pricing", stats), do: MarketingStats.hero_outcomes(stats)
  defp hero_outcomes(_page_name, _stats), do: []

  @spec hero_proof_caption(String.t()) :: String.t() | nil
  defp hero_proof_caption("landing"), do: "Updated from live workspace data every 10 minutes."
  defp hero_proof_caption("pricing"), do: "Updated from live workspace data every 10 minutes."
  defp hero_proof_caption(_page_name), do: nil

  @spec landing_block!([map()], String.t(), non_neg_integer()) :: map()
  defp landing_block!(blocks, type, occurrence \\ 0) do
    blocks
    |> Enum.filter(&(&1["type"] == type))
    |> Enum.at(occurrence)
    |> case do
      nil -> raise("missing landing block for type=#{type} occurrence=#{occurrence}")
      block -> block
    end
  end

  @spec landing_integrations() :: [String.t()]
  defp landing_integrations, do: @landing_integrations

  @spec hero_highlights(String.t()) :: list(map())
  defp hero_highlights("landing") do
    [
      %{
        icon: "sparkles",
        title: "AI writes & publishes",
        body: "50+ SEO articles per month, fully automated — no brief, no editing, no CMS work."
      },
      %{
        icon: "trending-up",
        title: "Rankings in 90 days",
        body: "Articles reach page one within 12 weeks, tracked live via GSC."
      },
      %{
        icon: "hexagon",
        title: "Client sites at scale",
        body: "Managed blog per site, custom domain, auto-publish from day one."
      }
    ]
  end

  defp hero_highlights("pricing") do
    Plans.pricing_hero_highlights()
  end

  defp hero_highlights("product_tour") do
    [
      %{
        icon: "search",
        title: "6 connected stages",
        body: "Research, brief, draft, optimize, review, publish."
      },
      %{
        icon: "sparkles",
        title: "No context reset",
        body: "Each stage inherits the previous decision instead of starting cold."
      },
      %{
        icon: "circle-dot",
        title: "Approval stays human",
        body: "The loop still pauses where brand judgment matters."
      }
    ]
  end

  defp hero_highlights("wordpress") do
    [
      %{
        icon: "link",
        title: "Direct publish",
        body: "Connect WordPress once and keep the workflow inside AutoPublish AI."
      },
      %{
        icon: "clock",
        title: "Queue + schedule",
        body: "Draft, review, and publish timing stay in one controlled system."
      },
      %{
        icon: "settings",
        title: "Guardrails built in",
        body: "Keep approvals and publishing rules around the CMS you already use."
      }
    ]
  end

  defp hero_highlights("micro_tools") do
    [
      %{
        icon: "sparkles",
        title: "Fast decisions",
        body: "Answer one content question without opening a heavyweight editor."
      },
      %{
        icon: "search",
        title: "Narrow outputs",
        body: "Each tool is tuned for one clear judgment instead of generic AI text."
      },
      %{
        icon: "arrow-right",
        title: "Workflow companion",
        body: "Use a utility and move straight back into the main publishing loop."
      }
    ]
  end

  defp hero_highlights("ai_writer") do
    [
      %{
        icon: "sparkles",
        title: "Angle to draft",
        body: "Go from brief direction to long-form first pass in one step."
      },
      %{
        icon: "file-text",
        title: "Structured output",
        body: "Generate usable headings, sections, and internal-link intent."
      },
      %{
        icon: "search",
        title: "Search-aware copy",
        body: "Draft around intent, entities, and snippet opportunities."
      }
    ]
  end

  defp hero_highlights("auto_blogging") do
    [
      %{
        icon: "clock",
        title: "Always-on cadence",
        body: "Keep content shipping on schedule without a manual calendar."
      },
      %{
        icon: "layers",
        title: "Multi-site rollout",
        body: "Run recurring publish loops across a whole client portfolio."
      },
      %{
        icon: "arrow-up-right",
        title: "Less ops drag",
        body: "Replace briefing, publishing, and queue management handoffs."
      }
    ]
  end

  defp hero_highlights("youtube_to_blog_post") do
    [
      %{
        icon: "file-text",
        title: "Video to article",
        body: "Turn source material into an SEO-ready long-form post."
      },
      %{
        icon: "sparkles",
        title: "Keep the angle",
        body: "Preserve the original insight while restructuring for search."
      },
      %{
        icon: "arrow-right",
        title: "Publish-ready flow",
        body: "Move from ingest to review and CMS handoff without copy-paste."
      }
    ]
  end

  defp hero_highlights("ai_search_visibility") do
    [
      %{
        icon: "search",
        title: "LLM citation tracking",
        body: "Watch where your content appears in AI search surfaces."
      },
      %{
        icon: "bar-chart-2",
        title: "Ranking context",
        body: "Pair AI visibility with organic search movement in one view."
      },
      %{
        icon: "arrow-up-right",
        title: "Update next",
        body: "See which pages deserve refresh work instead of guessing."
      }
    ]
  end

  defp hero_highlights("google_search_console") do
    [
      %{
        icon: "bar-chart-2",
        title: "GSC inside workflow",
        body: "Bring search data into planning instead of reading it in isolation."
      },
      %{
        icon: "search",
        title: "Find pages to improve",
        body: "Spot underperforming queries and route them into new briefs."
      },
      %{
        icon: "arrow-right",
        title: "Actionable next step",
        body: "Translate impressions and clicks into editorial decisions faster."
      }
    ]
  end

  defp hero_highlights("shopify_ai_app") do
    [
      %{
        icon: "hexagon",
        title: "Commerce-ready content",
        body: "Publish search content around collections, products, and themes."
      },
      %{
        icon: "sparkles",
        title: "Keep ops light",
        body: "Run brand-safe content without another channel-specific process."
      },
      %{
        icon: "arrow-up-right",
        title: "Support revenue pages",
        body: "Feed more qualified traffic into the catalog you already manage."
      }
    ]
  end

  defp hero_highlights("comparison_chatgpt") do
    [
      %{
        icon: "file-text",
        title: "System vs prompt",
        body: "Compare a full workflow engine with a drafting assistant."
      },
      %{
        icon: "layers",
        title: "Ops included",
        body: "Publishing, approvals, and monitoring stay connected after generation."
      },
      %{
        icon: "search",
        title: "Outcome focused",
        body: "The goal is rankings and client-site profit, not just output tokens."
      }
    ]
  end

  defp hero_highlights("onboarding") do
    [
      %{
        icon: "circle-dot",
        title: "Fast first setup",
        body: "Connect one site and get the loop live without complex onboarding."
      },
      %{
        icon: "settings",
        title: "Brand context first",
        body: "Establish site inputs once so later steps have the right context."
      },
      %{
        icon: "arrow-right",
        title: "Move into publishing",
        body: "Finish setup and go straight into research, drafting, and publish."
      }
    ]
  end

  defp hero_highlights(_page_name), do: []

  @spec hero_visual_callout(String.t()) :: map() | nil
  defp hero_visual_callout("landing") do
    Plans.landing_visual_callout()
  end

  defp hero_visual_callout("pricing") do
    Plans.pricing_visual_callout()
  end

  defp hero_visual_callout("product_tour") do
    %{
      eyebrow: "Connected loop",
      value: "06 stages",
      body: "Research to publish without restarting context at each step."
    }
  end

  defp hero_visual_callout("wordpress") do
    %{
      eyebrow: "Publish guardrails",
      value: "Review first",
      body: "Keep approvals, scheduling, and CMS delivery in one system."
    }
  end

  defp hero_visual_callout("micro_tools") do
    %{
      eyebrow: "Decision speed",
      value: "<60 sec",
      body: "Use a narrow tool and move back into the main workflow fast."
    }
  end

  defp hero_visual_callout("google_search_console") do
    %{
      eyebrow: "Search data",
      value: "Actionable",
      body: "Turn impressions and clicks into your next content move."
    }
  end

  defp hero_visual_callout("ai_search_visibility") do
    %{
      eyebrow: "AI search",
      value: "Trackable",
      body: "See citation movement alongside your broader SEO trend."
    }
  end

  defp hero_visual_callout(_page_name), do: nil

  @spec nav_link_active?(String.t(), String.t()) :: boolean()
  defp nav_link_active?(page_name, href) do
    href
    |> String.trim_leading("/")
    |> String.replace("-", "_")
    |> Kernel.==(page_name)
  end

  @spec titleize_slug(String.t()) :: String.t()
  defp titleize_slug(slug) do
    slug
    |> String.replace("-", " ")
    |> String.split(" ", trim: true)
    |> Enum.map_join(" ", &String.capitalize/1)
  end
end
