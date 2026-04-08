defmodule AutopublishAiWeb.Components.HighwayTheme do
  @moduledoc """
  HEEx components for the Highway blog theme.

  All components are scoped inside `.highway-theme` so CSS variables are
  inherited and the theme can be previewed inside other layouts.

  Design: dark GitHub-style tech editorial blog with 3-column layout.
  """

  use AutopublishAiWeb, :html
  alias AutopublishAiWeb.CoverImage
  import AutopublishAiWeb.Components.ThemeSearch

  # ── Navbar ──────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :nav_links, :list, required: true
  attr :current_path, :string, default: "/"
  attr :site_id, :string, required: true
  attr :subscribe_cta, :string, default: "Subscribe"
  attr :search_controls_id, :string, required: true

  @spec hw_navbar(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_navbar(assigns) do
    ~H"""
    <nav class="hw-navbar">
      <a class="hw-navbar__logo" href={"/preview/highway/#{@site_id}"}>
        <span class="hw-navbar__logo-mark">
          {String.first(@site_title) |> String.upcase()}
        </span>
        <span class="hw-navbar__logo-text">{@site_title}</span>
      </a>

      <.theme_search_trigger
        class="hw-navbar__search"
        label="Search articles"
        shortcut="⌘K"
        controls_id={@search_controls_id}
      />

      <div class="hw-navbar__right">
        <%= for link <- @nav_links do %>
          <a
            class={"hw-navbar__link#{if link["href"] == @current_path, do: " hw-navbar__link--active", else: ""}"}
            href={link["href"]}
          >
            {link["label"]}
          </a>
        <% end %>
        <a class="hw-btn hw-btn--secondary" href="#subscribe">Sign in</a>
        <a class="hw-btn hw-btn--primary" href="#subscribe">{@subscribe_cta}</a>
      </div>
    </nav>
    """
  end

  # ── Hero Subscribe ──────────────────────────────────────────────────────────

  attr :hero_title, :string, required: true
  attr :subscribe_cta, :string, required: true

  @spec hw_hero_subscribe(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_hero_subscribe(assigns) do
    ~H"""
    <section class="hw-hero-subscribe" id="subscribe">
      <h1 class="hw-hero-subscribe__title">{@hero_title}</h1>
      <form class="hw-hero-subscribe__form" method="get" action={~p"/auth"}>
        <input
          class="hw-hero-subscribe__input"
          type="email"
          name="email"
          placeholder="your@email.com"
          autocomplete="email"
          required
        />
        <button class="hw-btn hw-btn--primary" type="submit">{@subscribe_cta}</button>
      </form>
    </section>
    """
  end

  # ── Tab Bar ─────────────────────────────────────────────────────────────────

  attr :active_tab, :string, default: "latest"
  attr :site_id, :string, required: true

  @spec hw_tab_bar(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_tab_bar(assigns) do
    ~H"""
    <nav class="hw-tab-bar">
      <%= for {label, slug} <- [{"Latest", "latest"}, {"Featured", "featured"}, {"Most Read", "most-read"}, {"Categories", "categories"}] do %>
        <a
          class={"hw-tab#{if @active_tab == slug, do: " hw-tab--active", else: ""}"}
          href={"/preview/highway/#{@site_id}?tab=#{slug}"}
        >
          {label}
        </a>
      <% end %>
    </nav>
    """
  end

  # ── Left Sidebar ────────────────────────────────────────────────────────────

  attr :nav_links, :list, required: true
  attr :site_id, :string, required: true
  attr :current_path, :string, default: "/"

  @spec hw_sidebar_left(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_sidebar_left(assigns) do
    ~H"""
    <aside class="hw-sidebar-left">
      <div class="hw-sidebar-left__section">
        <span class="hw-sidebar-left__label">Navigate</span>
        <a
          class={"hw-sidebar-left__item#{if @current_path == "/preview/highway/#{@site_id}", do: " hw-sidebar-left__item--active", else: ""}"}
          href={"/preview/highway/#{@site_id}"}
        >
          Home
        </a>
        <%= for link <- @nav_links do %>
          <a
            class={"hw-sidebar-left__item#{if link["href"] == @current_path, do: " hw-sidebar-left__item--active", else: ""}"}
            href={"/preview/highway/#{@site_id}/tags/#{String.downcase(link["label"])}"}>
            {link["label"]}
          </a>
        <% end %>
      </div>

      <div class="hw-sidebar-left__divider"></div>

      <div class="hw-sidebar-left__section">
        <span class="hw-sidebar-left__label">Discover</span>
        <a class="hw-sidebar-left__item" href="#trending">Most Read</a>
        <a class="hw-sidebar-left__item" href="#popular-topics">New Writers</a>
        <a class="hw-sidebar-left__item" href="#about">Staff Picks</a>
      </div>
    </aside>
    """
  end

  # ── Right Sidebar ───────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true

  @spec hw_sidebar_right(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_sidebar_right(assigns) do
    ~H"""
    <aside class="hw-sidebar-right">
      <%= if length(@articles) > 0 do %>
        <div class="hw-sidebar-widget" id="trending">
          <p class="hw-sidebar-widget__title">Trending</p>
          <div class="hw-sidebar-widget__divider"></div>
          <%= for {article, i} <- Enum.with_index(Enum.take(@articles, 5), 1) do %>
            <div class="hw-trending-item">
              <span class="hw-trending-item__rank">{i}</span>
              <div class="hw-trending-item__body">
                <p class="hw-trending-item__title">
                  <a href={"/preview/highway/#{@site_id}/posts/#{article.slug}"}>
                    {article.title}
                  </a>
                </p>
                <span class="hw-trending-item__meta">{format_date(article.inserted_at)}</span>
              </div>
            </div>
          <% end %>
        </div>
      <% else %>
        <div class="hw-sidebar-widget" id="trending">
          <p class="hw-sidebar-widget__title">Trending</p>
          <div class="hw-sidebar-widget__divider"></div>
          <%= for {title, i} <- Enum.with_index(["Your top article will appear here", "Publish consistently to grow", "AutoPublish AI keeps the pipeline moving", "SEO traffic compounds over time", "Build your audience post by post"], 1) do %>
            <div class="hw-trending-item">
              <span class="hw-trending-item__rank">{i}</span>
              <div class="hw-trending-item__body">
                <p class="hw-trending-item__title">{title}</p>
                <span class="hw-trending-item__meta">Coming soon</span>
              </div>
            </div>
          <% end %>
        </div>
      <% end %>

      <div class="hw-sidebar-widget" id="popular-topics">
        <p class="hw-sidebar-widget__title">Popular Topics</p>
        <div class="hw-sidebar-widget__divider"></div>
        <div class="hw-tag-cloud">
          <%= for link <- @config["nav_links"] || [] do %>
            <a
              class="hw-tag"
              href={"/preview/highway/#{@site_id}/tags/#{String.downcase(link["label"])}"}
            >
              {"#" <> link["label"]}
            </a>
          <% end %>
          <%= if Enum.empty?(@config["nav_links"] || []) do %>
            <%= for tag <- ["Writing", "Tech", "SEO", "Growth", "Content"] do %>
              <span class="hw-tag">{"#" <> tag}</span>
            <% end %>
          <% end %>
        </div>
      </div>

      <div class="hw-sidebar-widget" id="about">
        <p class="hw-sidebar-widget__title">About</p>
        <div class="hw-sidebar-widget__divider"></div>
        <p class="theme-components__text-muted">
          {@config["site_tagline"] || "An independent publication."}
        </p>
      </div>
    </aside>
    """
  end

  # ── Article Row ─────────────────────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :index, :integer, default: 1

  @spec hw_article_row(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_article_row(assigns) do
    ~H"""
    <article class="hw-article-row">
      <span class="hw-article-row__number">{@index}</span>
      <div class="hw-article-row__body">
        <div class="hw-article-row__meta">
          <span class="hw-article-row__category">Article</span>
          <span class="hw-article-row__date">{format_date(@article.inserted_at)}</span>
        </div>
        <h2 class="hw-article-row__title">
          <a href={"/preview/highway/#{@site_id}/posts/#{@article.slug}"}>{@article.title}</a>
        </h2>
        <p class="hw-article-row__excerpt">
          {truncate(@article.meta_description || @article.title, 140)}
        </p>
        <div class="hw-article-row__footer">
          <div class="hw-article-row__author">
            <div class="hw-article-row__avatar">E</div>
            <span>Editor</span>
          </div>
          <a class="hw-article-row__read-more" href={"/preview/highway/#{@site_id}/posts/#{@article.slug}"}>
            Read →
          </a>
        </div>
      </div>
      <img
        class="hw-article-row__thumbnail"
        src={article_card_image_url(@article, @site_title, @site_id, @index)}
        alt={@article.title}
        loading="lazy"
      />
    </article>
    """
  end

  # ── Empty State Row ─────────────────────────────────────────────────────────

  attr :title, :string, required: true
  attr :excerpt, :string, default: "Publish an article to populate this feed with real posts."

  @spec hw_placeholder_row(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_placeholder_row(assigns) do
    ~H"""
    <article class="hw-article-row">
      <div class="hw-article-row__body">
        <div class="hw-article-row__meta">
          <span class="hw-article-row__category">No published articles</span>
        </div>
        <h2 class="hw-article-row__title">{@title}</h2>
        <p class="hw-article-row__excerpt">{@excerpt}</p>
      </div>
    </article>
    """
  end

  # ── Feed Section ────────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true

  @spec hw_feed_section(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_feed_section(assigns) do
    ~H"""
    <div class="hw-content-area">
      <div class="hw-section-header" id="latest-articles">
        <h2 class="hw-section-header__title">Latest Articles</h2>
        <a class="hw-section-header__link" href="#latest-articles">View all →</a>
      </div>

      <%= if Enum.empty?(@articles) do %>
        <.hw_placeholder_row
          title="No published articles yet"
          excerpt="Publish the first article to populate this feed with real posts."
        />
      <% else %>
        <%= for {article, i} <- Enum.with_index(@articles, 1) do %>
          <.hw_article_row article={article} site_title={@site_title} site_id={@site_id} index={i} />
        <% end %>
      <% end %>
    </div>
    """
  end

  # ── Footer ──────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :footer_tagline, :string, required: true
  attr :nav_links, :list, required: true
  attr :footer_links, :list, required: true
  attr :social_links, :list, required: true

  @spec hw_footer(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_footer(assigns) do
    ~H"""
    <footer class="hw-footer">
      <div class="hw-footer__top">
        <div class="hw-footer__brand">
          <span class="hw-footer__logo">
            <span class="hw-footer__logo-mark">
              {String.first(@site_title) |> String.upcase()}
            </span>
            {@site_title}
          </span>
          <p class="hw-footer__tagline">{@footer_tagline}</p>
          <div class="hw-footer__social">
            <%= for social <- @social_links do %>
              <%= if social["href"] && social["href"] != "" do %>
                <a class="hw-footer__social-link" href={social["href"]} target="_blank" rel="noopener">
                  {social["platform"]}
                </a>
              <% end %>
            <% end %>
          </div>
        </div>

        <div class="hw-footer__columns">
          <div class="hw-footer__col">
            <span class="hw-footer__col-label">Explore</span>
            <%= for link <- @nav_links do %>
              <a class="hw-footer__col-link" href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>

          <div class="hw-footer__col">
            <span class="hw-footer__col-label">More</span>
            <%= for link <- @footer_links do %>
              <a class="hw-footer__col-link" href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>
        </div>
      </div>

      <p class="hw-footer__copyright">
        © {Date.utc_today().year} {@site_title}. Published with
        <a href="https://autopublishai.com" target="_blank" rel="noopener">autopublishai.com</a>
      </p>
    </footer>
    """
  end

  @spec article_card_image_url(map(), String.t(), String.t(), integer()) :: String.t()
  defp article_card_image_url(article, site_title, site_id, index) do
    CoverImage.article_card_url(article.slug || to_string(article.id), %{
      kind: "cover",
      page: "article",
      variant: "row",
      title: article.title,
      description: article.meta_description || article.title,
      site: site_title,
      meta: "Row #{index}",
      cta: "Read more",
      seed: article.id || index,
      site_id: site_id
    })
  end

  # ── Article Detail Page ────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :slug, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true

  @spec hw_article_page(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_article_page(assigns) do
    article = Enum.find(assigns.articles, fn a -> a.slug == assigns.slug end)
    assigns = assign(assigns, :article, article)

    ~H"""
    <div class="hw-main-layout">
      <.hw_sidebar_left nav_links={@config["nav_links"] || []} site_id={@site_id} />
      <div class="hw-content-area">
        <div class="hw-article-container">
          <%= if @article do %>
            <a class="hw-article__back" href={"/preview/highway/#{@site_id}"}>
              ← {@config["site_title"]}
            </a>
            <article>
              <span class="hw-article__category-badge">Article</span>
              <h1 class="hw-article__title">{@article.title}</h1>
              <div class="hw-article__meta">
                <span>{format_date(@article.inserted_at)}</span>
                <span>·</span>
                <span>Editor</span>
              </div>
              <div class="hw-article__divider"></div>
              <div class="hw-article__body">
                <%= if is_binary(@article.content_html) and String.trim(@article.content_html) != "" do %>
                  <%= raw(@article.content_html) %>
                <% else %>
                  <%= for para <- String.split(@article.content_markdown || "", ~r/\n\n+/, trim: true) do %>
                    <p>{para}</p>
                  <% end %>
                <% end %>
                <%= if (is_nil(@article.content_html) or @article.content_html == "") and (is_nil(@article.content_markdown) or @article.content_markdown == "") do %>
                  <p class="hw-article__empty">This article is still being drafted.</p>
                <% end %>
              </div>
            </article>
          <% else %>
            <div class="hw-article-notfound">
              <p>Article not found.</p>
              <a class="hw-article__back" href={"/preview/highway/#{@site_id}"}>← Return home</a>
            </div>
          <% end %>
        </div>
      </div>
      <div class="hw-sidebar-right">
        <div class="hw-sidebar-widget">
          <p class="hw-sidebar-widget__title">About this publication</p>
          <div class="hw-sidebar-widget__divider"></div>
          <p class="theme-components__text-muted">
            {@config["site_tagline"] || "An independent publication."}
          </p>
        </div>
      </div>
    </div>
    """
  end

  # ── Tag / Category Page ────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :tag, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true

  @spec hw_tag_page(map()) :: Phoenix.LiveView.Rendered.t()
  def hw_tag_page(assigns) do
    ~H"""
    <div class="hw-main-layout">
      <.hw_sidebar_left nav_links={@config["nav_links"] || []} site_id={@site_id} current_path={"/preview/highway/#{@site_id}/tags/#{@tag}"} />
      <div class="hw-content-area">
        <div class="hw-tag-hero">
          <a class="hw-article__back" href={"/preview/highway/#{@site_id}"}>← {@config["site_title"]}</a>
          <p class="hw-tag-hero__label">Category</p>
          <h1 class="hw-tag-hero__title">{String.capitalize(@tag)}</h1>
          <p class="hw-tag-hero__subtitle">All articles in this category</p>
        </div>
        <%= if Enum.empty?(@articles) do %>
          <.hw_placeholder_row
            title="No published articles yet"
            excerpt={"Articles tagged '#{@tag}' will appear here once they are published."}
          />
        <% else %>
          <%= for {article, i} <- Enum.with_index(@articles, 1) do %>
            <.hw_article_row article={article} site_title={@config["site_title"]} site_id={@site_id} index={i} />
          <% end %>
        <% end %>
      </div>
      <.hw_sidebar_right articles={@articles} site_id={@site_id} config={@config} />
    </div>
    """
  end

  # ── Helpers ────────────────────────────────────────────────────────────────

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
end
