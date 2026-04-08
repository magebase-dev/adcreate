defmodule AutopublishAiWeb.Components.GroovyTheme do
  @moduledoc """
  HEEx components for the Groovy blog theme.

  Playful colourful Ghost-style theme. Teal background, cream card panels,
  hot-pink accents, per-article pastel card colours, and a pill-shaped navbar.
  """

  use AutopublishAiWeb, :html
  alias AutopublishAiWeb.CoverImage
  import AutopublishAiWeb.Components.ThemeSearch

  # ── Pastel colour cycling (matches groovy.css --gv-card-cN) ──────────────

  @card_colours ~w(c1 c2 c3 c4 c5 c6)

  defp card_colour(index), do: Enum.at(@card_colours, rem(index, 6))

  # ── Navbar ─────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :nav_links, :list, required: true
  attr :current_path, :string, default: "/"
  attr :site_id, :string, required: true
  attr :search_controls_id, :string, required: true
  attr :signup_url, :string, default: "/auth"

  @spec gv_navbar(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_navbar(assigns) do
    ~H"""
    <div class="gv-navbar-wrap">
      <nav class="gv-navbar">
        <a class="gv-navbar__logo" href={"/preview/groovy/#{@site_id}"}>{@site_title}</a>

        <div class="gv-navbar__links">
          <a
            class="gv-navbar__link"
            href={"/preview/groovy/#{@site_id}"}
          >
            Home
          </a>
          <%= for link <- Enum.take(@nav_links, 4) do %>
            <a class="gv-navbar__link" href={link["href"]}>
              {link["label"]}
            </a>
          <% end %>
        </div>

        <div class="gv-navbar__right">
          <.theme_search_trigger
            class="gv-navbar__link"
            label="🔍"
            controls_id={@search_controls_id}
          />
          <a class="gv-navbar__signin" href={@signup_url}>Sign In</a>
          <a class="gv-navbar__social-link" href="#" title="RSS">
            <svg class="gv-navbar__social-icon" viewBox="0 0 20 20" fill="currentColor">
              <path d="M3.75 3a.75.75 0 000 1.5A11.75 11.75 0 0115.5 16.25a.75.75 0 001.5 0A13.25 13.25 0 003.75 3zm0 4.5a.75.75 0 000 1.5A7.25 7.25 0 0111 15.25a.75.75 0 001.5 0A8.75 8.75 0 003.75 7.5zM3 13.25a2.25 2.25 0 114.5 0 2.25 2.25 0 01-4.5 0z"/>
            </svg>
          </a>
        </div>
      </nav>
    </div>
    """
  end

  # ── Decorative background shapes ──────────────────────────────────────────

  @spec gv_bg_decos(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_bg_decos(assigns) do
    ~H"""
    <%= for {cls, shape} <- deco_elements() do %>
      <div class={"gv-deco #{cls}"}>
        <%= if shape == :pencil do %>
          <svg class="gv-deco-pencil-svg" viewBox="0 0 24 80" fill="none" xmlns="http://www.w3.org/2000/svg">
            <rect x="7" y="0" width="10" height="60" rx="2" fill="rgba(255,255,255,0.60)"/>
            <polygon points="7,60 17,60 12,75" fill="rgba(255,220,100,0.85)"/>
            <rect x="7" y="55" width="10" height="6" fill="rgba(255,255,255,0.35)"/>
          </svg>
        <% else %>
          <div class="gv-deco-dot"></div>
        <% end %>
      </div>
    <% end %>
    """
  end

  @spec deco_elements() :: [{String.t(), :pencil | :dot}]
  defp deco_elements do
    [
      {"gv-deco--pencil1", :pencil},
      {"gv-deco--pencil2", :pencil},
      {"gv-deco--pencil3", :pencil},
      {"gv-deco--pencil4", :pencil},
      {"gv-deco--pencil5", :pencil},
      {"gv-deco--pencil6", :pencil},
      {"gv-deco--pencil7", :pencil},
      {"gv-deco--dot1", :dot},
      {"gv-deco--dot2", :dot},
      {"gv-deco--dot3", :dot},
      {"gv-deco--dot4", :dot}
    ]
  end

  # ── Article card (grid / home) ─────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :index, :integer, default: 0
  attr :base_path, :string, default: ""

  @spec gv_article_card(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_article_card(assigns) do
    assigns = assign(assigns, :colour, card_colour(assigns.index))

    ~H"""
    <article class="gv-card">
      <div class={"gv-card__thumb gv-card__thumb--#{@colour}"}>
        <img
          class="gv-card__thumb-img"
          src={card_image_url(@article, @site_title, @site_id, @index)}
          alt={@article.title}
          loading="lazy"
        />
        <div class="gv-card__play">
          <svg viewBox="0 0 16 16"><polygon points="5,3 13,8 5,13"/></svg>
        </div>
      </div>

      <div class="gv-card__body">
        <div class="gv-card__badge-row">
          <span class="gv-card__badge">Article</span>
          <span class="gv-card__meta">{format_date(@article.inserted_at)}</span>
        </div>

        <h2 class="gv-card__title">
          <a href={"#{@base_path}/posts/#{@article.slug}"}>{@article.title}</a>
        </h2>
        <p class="gv-card__excerpt">{truncate(@article.meta_description || @article.title, 110)}</p>
      </div>

      <div class="gv-card__footer">
        <div class="gv-card__author">
          <div class="gv-card__avatar">
            {String.first(@site_title) |> String.upcase()}
          </div>
          <span class="gv-card__author-name">Editor</span>
        </div>
        <a class="gv-card__cta" href={"#{@base_path}/posts/#{@article.slug}"}>Continue Reading</a>
      </div>
    </article>
    """
  end

  # ── Empty / placeholder card ───────────────────────────────────────────────

  attr :title, :string, required: true
  attr :body, :string, default: "Publish an article to populate this section with real content."

  @spec gv_empty_card(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_empty_card(assigns) do
    ~H"""
    <div class="gv-empty-card">
      <p class="gv-empty-card__title">{@title}</p>
      <p class="gv-empty-card__body">{@body}</p>
    </div>
    """
  end

  # ── Home grid section ──────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :base_path, :string, default: ""

  @spec gv_home_grid(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_home_grid(assigns) do
    ~H"""
    <%= if Enum.empty?(@articles) do %>
      <.gv_empty_card
        title="No published articles yet"
        body="Publish your first article to populate this blog with real content."
      />
    <% else %>
      <div class="gv-grid">
        <%= for {article, i} <- Enum.with_index(@articles) do %>
          <.gv_article_card
            article={article}
            site_title={@site_title}
            site_id={@site_id}
            index={i}
            base_path={@base_path}
          />
        <% end %>
      </div>

      <%= if length(@articles) >= 6 do %>
        <div class="gv-pagination">
          <span class="gv-pagination__label">Page 1 of 1</span>
        </div>
      <% end %>
    <% end %>
    """
  end

  # ── Meet the authors section ───────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :site_id, :string, required: true

  @spec gv_authors_section(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_authors_section(assigns) do
    ~H"""
    <div class="gv-authors-section">
      <span class="gv-authors-section__heading">Meet the Authors</span>
      <div class="gv-author-grid">
        <%= for {label, initials, colour} <- static_authors(@site_title) do %>
          <div class="gv-author-card">
            <div class="gv-author-card__avatar-placeholder gv-#{colour}">
              {initials}
            </div>
            <div class="gv-author-card__name">{label}</div>
            <div class="gv-author-card__socials">
              <a class="gv-author-card__social-link" href="#" title="X">𝕏</a>
              <a class="gv-author-card__social-link" href="#" title="Facebook">f</a>
            </div>
          </div>
        <% end %>
      </div>
    </div>
    """
  end

  @spec static_authors(String.t()) :: [{String.t(), String.t(), String.t()}]
  defp static_authors(site_title) do
    first = String.first(site_title) |> String.upcase()

    [
      {"#{first}. Editor", first, "c1"},
      {"Staff Writer", "S", "c2"},
      {"Guest Author", "G", "c3"},
      {"Jr. Editor", "J", "c4"}
    ]
  end

  # ── Sidebar ────────────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :nav_links, :list, default: []
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec gv_sidebar(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_sidebar(assigns) do
    ~H"""
    <aside class="gv-sidebar">
      <%!-- About Me --%>
      <div class="gv-sidebar-widget">
        <h3 class="gv-sidebar-widget__title">About Me</h3>
        <div class="gv-sidebar-author">
          <div class="gv-sidebar-author__avatar">
            {String.first(@site_title) |> String.upcase()}
          </div>
          <div class="gv-sidebar-author__name">{@site_title}</div>
          <p class="gv-sidebar-author__bio">
            {@config["footer_tagline"] || @config["site_tagline"] || "Independent publication."}
          </p>
          <div class="gv-sidebar-author__socials">
            <%= for social <- (@config["social_links"] || []) |> Enum.take(3) do %>
              <%= if social["href"] && social["href"] != "" do %>
                <a class="gv-sidebar-author__social" href={social["href"]} target="_blank" rel="noopener">
                  {String.first(social["platform"] || "S") |> String.upcase()}
                </a>
              <% end %>
            <% end %>
          </div>
        </div>
      </div>

      <%!-- Featured Articles --%>
      <%= if length(@articles) > 0 do %>
        <div class="gv-sidebar-widget">
          <h3 class="gv-sidebar-widget__title">Featured Articles</h3>
          <div class="gv-sidebar-featured-list">
            <%= for {article, i} <- Enum.with_index(Enum.take(@articles, 3)) do %>
              <div class="gv-sidebar-featured-item">
                <div class={"gv-sidebar-featured-item__thumb-placeholder gv-sidebar-featured-item__thumb--#{card_colour(i)}"}>
                </div>
                <div class="gv-sidebar-featured-item__info">
                  <a class="gv-sidebar-featured-item__title" href={"#{@base_path}/posts/#{article.slug}"}>
                    {article.title}
                  </a>
                  <span class="gv-sidebar-featured-item__date">{format_date(article.inserted_at)}</span>
                </div>
              </div>
            <% end %>
          </div>
        </div>
      <% end %>

      <%!-- Follow Me --%>
      <div class="gv-sidebar-widget">
        <h3 class="gv-sidebar-widget__title">Follow Me!</h3>
        <div class="gv-sidebar-follow-list">
          <%= for {label, icon} <- [{"Facebook", "f"}, {"Twitter / X", "𝕏"}, {"Instagram", "◎"}, {"RSS", "⊏"}] do %>
            <a class="gv-sidebar-follow-link" href="#">
              <span class="gv-sidebar-follow-icon">{icon}</span>
              {label}
            </a>
          <% end %>
        </div>
      </div>

      <%!-- Tag Cloud --%>
      <%= if length(@nav_links) > 0 do %>
        <div class="gv-sidebar-widget">
          <h3 class="gv-sidebar-widget__title">Tag Cloud</h3>
          <div class="gv-sidebar-tags">
            <%= for {link, i} <- Enum.with_index(@nav_links) do %>
              <a
                class={"gv-sidebar-tag gv-sidebar-tag--#{card_colour(i)}"}
                href={link["href"]}
              >
                {"#" <> link["label"]}
              </a>
            <% end %>
          </div>
        </div>
      <% end %>
    </aside>
    """
  end

  # ── Article row card (tag page) ────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :index, :integer, default: 0
  attr :base_path, :string, default: ""

  @spec gv_row_card(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_row_card(assigns) do
    assigns = assign(assigns, :colour, card_colour(assigns.index))

    ~H"""
    <article class="gv-row-card">
      <div class={"gv-row-card__thumb gv-row-card__thumb--#{@colour}"}>
        <img
          class="gv-row-card__thumb-img"
          src={card_image_url(@article, @site_title, @site_id, @index)}
          alt={@article.title}
          loading="lazy"
        />
        <div class="gv-row-card__play">
          <svg viewBox="0 0 16 16"><polygon points="5,3 13,8 5,13" fill="white"/></svg>
        </div>
      </div>

      <div class="gv-row-card__body">
        <div>
          <div class="gv-row-card__meta">
            <span class="gv-row-card__badge">Article</span>
            <span class="gv-row-card__date">{format_date(@article.inserted_at)} · 3 min read</span>
          </div>
          <h2 class="gv-row-card__title">
            <a href={"#{@base_path}/posts/#{@article.slug}"}>{@article.title}</a>
          </h2>
          <p class="gv-row-card__excerpt">{truncate(@article.meta_description || @article.title, 130)}</p>
        </div>

        <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;">
          <a class="gv-row-card__cta" href={"#{@base_path}/posts/#{@article.slug}"}>
            Continue Reading →
          </a>
          <div class="gv-row-card__author">
            <div class="gv-row-card__avatar">
              {String.first(@site_title) |> String.upcase()}
            </div>
            <span style="font-size:12px;color:var(--gv-text-muted);font-weight:600;">Editor</span>
          </div>
        </div>
      </div>
    </article>
    """
  end

  # ── Footer ─────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :articles, :list, required: true
  attr :nav_links, :list, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec gv_footer(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_footer(assigns) do
    ~H"""
    <footer class="gv-footer">
      <div class="gv-footer__main">
        <div class="gv-footer__brand">
          <span class="gv-footer__logo">{@site_title}</span>
          <p class="gv-footer__tagline">
            {@config["footer_tagline"] || @config["site_tagline"] ||
              "A super modern theme following the latest trends with premium Membership."}
          </p>
        </div>

        <div>
          <p class="gv-footer__col-title">Latest Articles</p>
          <ol class="gv-footer__article-list">
            <%= for {article, i} <- Enum.with_index(Enum.take(@articles, 3)) do %>
              <li class="gv-footer__article-item">
                <span class="gv-footer__article-num">{i + 1}</span>
                <div class="gv-footer__article-info">
                  <a class="gv-footer__article-title" href={"#{@base_path}/posts/#{article.slug}"}>
                    {article.title}
                  </a>
                  <span class="gv-footer__article-date">{format_date(article.inserted_at)}</span>
                </div>
              </li>
            <% end %>
          </ol>
        </div>

        <div>
          <p class="gv-footer__col-title">Tag Cloud</p>
          <div class="gv-footer__tag-cloud">
            <%= for {link, i} <- Enum.with_index(@nav_links) do %>
              <a class={"gv-footer__tag gv-sidebar-tag--#{card_colour(i)}"} href={link["href"]}>
                {"#" <> link["label"]}
              </a>
            <% end %>
            <%= if Enum.empty?(@nav_links) do %>
              <%= for {tag, i} <- Enum.with_index(["Writing", "SEO", "Content", "Growth", "Tech"]) do %>
                <span class={"gv-footer__tag gv-sidebar-tag--#{card_colour(i)}"}>{"#" <> tag}</span>
              <% end %>
            <% end %>
          </div>
        </div>

        <div>
          <p class="gv-footer__col-title">Follow Me!</p>
          <div class="gv-footer__social-list">
            <%= for {label, icon} <- [{"Facebook", "f"}, {"Twitter / X", "𝕏"}, {"Instagram", "◎"}, {"RSS", "⊏"}] do %>
              <a class="gv-footer__social-link" href="#">
                <span class="gv-footer__social-icon">{icon}</span>
                {label}
              </a>
            <% end %>
          </div>
        </div>
      </div>

      <%!-- Newsletter --%>
      <div class="gv-newsletter">
        <div class="gv-newsletter__inner">
          <h2 class="gv-newsletter__title">Subscribe to our Newsletter</h2>
          <form class="gv-newsletter__form" method="get" action="/auth">
            <input
              class="gv-newsletter__input"
              type="email"
              name="email"
              placeholder="Enter your email address"
              autocomplete="email"
              required
            />
            <button class="gv-newsletter__btn" type="submit">Submit</button>
          </form>
          <p class="gv-newsletter__fine-print">
            Subscribe to our email newsletter and unlock access to
            <strong>members-only</strong> content and <strong>exclusive updates</strong>.
          </p>
        </div>
      </div>

      <div class="gv-footer__bottom-bar">
        <div class="gv-footer__legal">
          <a href="#">Terms &amp; Conditions</a>
          <span class="gv-footer__legal-dot">·</span>
          <a href="#">FAQ</a>
          <span class="gv-footer__legal-dot">·</span>
          <a href="#">Privacy Policy</a>
          <span class="gv-footer__legal-dot">·</span>
          <span>Published with <strong>AutoPublish AI</strong></span>
        </div>
      </div>
    </footer>
    """
  end

  # ── Home page ──────────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true
  attr :search_payload, :map, required: true
  attr :current_path, :string, default: "/"
  attr :base_path, :string, default: ""

  @spec gv_home_page(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_home_page(assigns) do
    nav_links = assigns.config["nav_links"] || []
    assigns = assign(assigns, :nav_links, nav_links)

    ~H"""
    <div class="groovy-theme">
      <.gv_bg_decos />
      <div class="gv-canvas">
        <.gv_navbar
          site_title={@config["site_title"] || @site_title}
          nav_links={@nav_links}
          current_path={@current_path}
          site_id={@site_id}
          search_controls_id={@search_payload[:root_id] || @search_payload["root_id"] || "gv-search"}
        />

        <.theme_search_modal theme="groovy" search_payload={@search_payload} />

        <div class="gv-content">
          <.gv_home_grid
            articles={@articles}
            site_title={@config["site_title"] || @site_title}
            site_id={@site_id}
            base_path={@base_path}
          />
          <.gv_authors_section
            site_title={@config["site_title"] || @site_title}
            site_id={@site_id}
          />
        </div>

        <.gv_footer
          site_title={@config["site_title"] || @site_title}
          articles={@articles}
          nav_links={@nav_links}
          config={@config}
          base_path={@base_path}
        />
      </div>
    </div>
    """
  end

  # ── Article detail page ────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :slug, :string, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true
  attr :current_path, :string, default: "/"
  attr :search_payload, :map, required: true
  attr :base_path, :string, default: ""

  @spec gv_article_page(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_article_page(assigns) do
    article = Enum.find(assigns.articles, fn a -> a.slug == assigns.slug end)
    nav_links = assigns.config["nav_links"] || []
    assigns = assign(assigns, :article, article)
    assigns = assign(assigns, :nav_links, nav_links)

    ~H"""
    <div class="groovy-theme">
      <.gv_bg_decos />
      <div class="gv-canvas">
        <.gv_navbar
          site_title={@config["site_title"] || @site_title}
          nav_links={@nav_links}
          current_path={@current_path}
          site_id={@site_id}
          search_controls_id={@search_payload[:root_id] || @search_payload["root_id"] || "gv-search"}
        />

        <.theme_search_modal theme="groovy" search_payload={@search_payload} />

        <div class="gv-content">
          <div class="gv-article-layout">
            <main>
              <a class="gv-article__back" href={@base_path}>
                ← Back to {@config["site_title"] || @site_title}
              </a>

              <%= if @article do %>
                <article class="gv-article">
                  <div class="gv-article__hero gv-card__thumb--#{card_colour(0)}">
                    <img
                      class="gv-article__hero-img"
                      src={card_image_url(@article, @config["site_title"] || @site_title, @site_id, 0)}
                      alt={@article.title}
                      loading="eager"
                    />
                    <div class="gv-article__hero-overlay">
                      <div class="gv-article__hero-meta">
                        <span class="gv-article__hero-badge">Article</span>
                        <span class="gv-article__hero-date">{format_date(@article.inserted_at)}</span>
                      </div>
                      <h1 class="gv-article__hero-title">{@article.title}</h1>
                    </div>
                  </div>

                  <div class="gv-article__body">
                    <%= if is_binary(@article.content_html) and String.trim(@article.content_html) != "" do %>
                      <%= raw(@article.content_html) %>
                    <% else %>
                      <%= for para <- String.split(@article.content_markdown || "", ~r/\n\n+/, trim: true) do %>
                        <p>{para}</p>
                      <% end %>
                      <%= if blank_content?(@article) do %>
                        <p class="gv-article__draft-notice">This article is still being drafted.</p>
                      <% end %>
                    <% end %>
                  </div>
                </article>
              <% else %>
                <div class="gv-empty-card">
                  <p class="gv-empty-card__title">Article not found</p>
                  <p class="gv-empty-card__body">
                    <a href={@base_path}>← Return to home</a>
                  </p>
                </div>
              <% end %>
            </main>

            <.gv_sidebar
              articles={@articles}
              site_title={@config["site_title"] || @site_title}
              site_id={@site_id}
              nav_links={@nav_links}
              config={@config}
              base_path={@base_path}
            />
          </div>
        </div>

        <.gv_footer
          site_title={@config["site_title"] || @site_title}
          articles={@articles}
          nav_links={@nav_links}
          config={@config}
          base_path={@base_path}
        />
      </div>
    </div>
    """
  end

  # ── Tag archive page ───────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :tag, :string, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true
  attr :current_path, :string, default: "/"
  attr :search_payload, :map, required: true
  attr :base_path, :string, default: ""

  @spec gv_tag_page(map()) :: Phoenix.LiveView.Rendered.t()
  def gv_tag_page(assigns) do
    nav_links = assigns.config["nav_links"] || []
    assigns = assign(assigns, :nav_links, nav_links)

    ~H"""
    <div class="groovy-theme">
      <.gv_bg_decos />
      <div class="gv-canvas">
        <.gv_navbar
          site_title={@config["site_title"] || @site_title}
          nav_links={@nav_links}
          current_path={@current_path}
          site_id={@site_id}
          search_controls_id={@search_payload[:root_id] || @search_payload["root_id"] || "gv-search"}
        />

        <.theme_search_modal theme="groovy" search_payload={@search_payload} />

        <div class="gv-content">
          <div class="gv-tag-layout">
            <main>
              <div class="gv-tag-heading">
                #<%= String.capitalize(@tag) %>
              </div>

              <%= if Enum.empty?(@articles) do %>
                <.gv_empty_card
                  title={"No articles tagged ##{@tag} yet"}
                  body="Publish articles with this tag to see them listed here."
                />
              <% else %>
                <div class="gv-tag-list">
                  <%= for {article, i} <- Enum.with_index(@articles) do %>
                    <.gv_row_card
                      article={article}
                      site_title={@config["site_title"] || @site_title}
                      site_id={@site_id}
                      index={i}
                      base_path={@base_path}
                    />
                  <% end %>
                </div>
              <% end %>

              <div class="gv-pagination">
                <span class="gv-pagination__label">
                  Page 1 of 1
                </span>
              </div>
            </main>

            <.gv_sidebar
              articles={@articles}
              site_title={@config["site_title"] || @site_title}
              site_id={@site_id}
              nav_links={@nav_links}
              config={@config}
              base_path={@base_path}
            />
          </div>
        </div>

        <.gv_footer
          site_title={@config["site_title"] || @site_title}
          articles={@articles}
          nav_links={@nav_links}
          config={@config}
          base_path={@base_path}
        />
      </div>
    </div>
    """
  end

  # ── Helpers ───────────────────────────────────────────────────────────────

  @spec card_image_url(map(), String.t(), String.t(), non_neg_integer()) :: String.t()
  defp card_image_url(article, site_title, site_id, index) do
    CoverImage.article_card_url(article.slug || to_string(article.id), %{
      kind: "cover",
      page: "article",
      variant: "card",
      title: article.title,
      description: article.meta_description || article.title,
      site: site_title,
      meta: "#{index + 1}",
      cta: "Continue Reading",
      seed: article.id || article.slug,
      site_id: site_id
    })
  end

  @spec format_date(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_date(nil), do: "—"

  defp format_date(%DateTime{} = dt) do
    "#{month_abbr(dt.month)} #{dt.day}, #{dt.year}"
  end

  defp format_date(%NaiveDateTime{} = ndt) do
    "#{month_abbr(ndt.month)} #{ndt.day}, #{ndt.year}"
  end

  @spec month_abbr(1..12) :: String.t()
  defp month_abbr(1), do: "Jan"
  defp month_abbr(2), do: "Feb"
  defp month_abbr(3), do: "Mar"
  defp month_abbr(4), do: "Apr"
  defp month_abbr(5), do: "May"
  defp month_abbr(6), do: "Jun"
  defp month_abbr(7), do: "Jul"
  defp month_abbr(8), do: "Aug"
  defp month_abbr(9), do: "Sep"
  defp month_abbr(10), do: "Oct"
  defp month_abbr(11), do: "Nov"
  defp month_abbr(12), do: "Dec"

  @spec truncate(String.t() | nil, non_neg_integer()) :: String.t()
  defp truncate(nil, _), do: ""
  defp truncate(text, max) when byte_size(text) <= max, do: text
  defp truncate(text, max), do: String.slice(text, 0, max) <> "…"

  @spec blank_content?(map()) :: boolean()
  defp blank_content?(article) do
    html = article.content_html
    md = article.content_markdown
    (is_nil(html) or html == "") and (is_nil(md) or md == "")
  end
end
