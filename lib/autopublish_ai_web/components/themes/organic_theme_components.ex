defmodule AutopublishAiWeb.Components.OrganicTheme do
  @moduledoc """
  HEEx components for the Organic blog theme.

  All components are scoped inside `.organic-theme` so CSS variables are
  inherited and the theme can be previewed inside other layouts.
  """

  use AutopublishAiWeb, :html
  alias AutopublishAiWeb.CoverImage
  import AutopublishAiWeb.Components.ThemeSearch

  # ── Navbar ──────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :nav_links, :list, required: true
  attr :current_path, :string, default: "/"
  attr :site_id, :string, required: true
  attr :search_controls_id, :string, required: true

  @spec og_navbar(map()) :: Phoenix.LiveView.Rendered.t()
  def og_navbar(assigns) do
    ~H"""
    <nav class="og-navbar">
      <a class="og-navbar__logo" href={"/preview/#{@site_id}"}>{@site_title}</a>

      <div class="og-navbar__center">
        <%= for link <- @nav_links do %>
          <a
            class={"og-navbar__link#{if link["href"] == @current_path, do: " og-navbar__link--active", else: ""}"}
            href={link["href"]}
          >
            {link["label"]}
          </a>
        <% end %>
        <a class="og-navbar__link" href="/authors">Authors</a>
      </div>

      <div class="og-navbar__right">
        <.theme_search_trigger
          class="og-btn og-btn--ghost og-navbar__search-trigger"
          label="Search"
          controls_id={@search_controls_id}
        />
        <a class="og-btn og-btn--primary" href="#subscribe">Subscribe</a>
      </div>
    </nav>
    """
  end

  # ── Hero ────────────────────────────────────────────────────────────────────

  attr :hero_title, :string, required: true
  attr :hero_subtitle, :string, required: true
  attr :subscribe_cta, :string, required: true

  @spec og_hero(map()) :: Phoenix.LiveView.Rendered.t()
  def og_hero(assigns) do
    ~H"""
    <section class="og-hero" id="subscribe">
      <div class="og-hero__inner">
        <h1 class="og-hero__title">{@hero_title}</h1>
        <p class="og-hero__subtitle">{@hero_subtitle}</p>

        <form class="og-hero__form" method="get" action={~p"/auth"}>
          <input
            class="og-hero__input"
            type="email"
            name="email"
            placeholder="Your email address"
            autocomplete="email"
            required
          />
          <button class="og-btn og-btn--primary" type="submit">{@subscribe_cta}</button>
        </form>
      </div>
    </section>
    """
  end

  # ── Article Card ────────────────────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true
  attr :badge, :string, default: nil

  @spec og_article_card(map()) :: Phoenix.LiveView.Rendered.t()
  def og_article_card(assigns) do
    ~H"""
    <article class="og-card">
      <img
        class="og-card__image"
        src={article_card_image_url(@article, @site_title, @site_id, @badge)}
        alt={@article.title}
        loading="lazy"
      />
      <div class="og-card__body">
        <div class="og-card__meta">
          {format_date(@article.inserted_at)} · {if @badge, do: String.upcase(@badge), else: "ARTICLE"}
        </div>
        <h2 class="og-card__title">
          <a href={"/preview/#{@site_id}/posts/#{@article.slug}"}>{@article.title}</a>
        </h2>
        <p class="og-card__excerpt">
          {truncate(@article.meta_description || @article.title, 120)}
        </p>
      </div>
      <div class="og-card__footer">
        <div class="og-card__author">
          <div class="og-card__avatar">A</div>
          <span>Editor</span>
        </div>
        <span class="og-badge og-badge--muted">Read more →</span>
      </div>
    </article>
    """
  end

  # ── Empty State Card ───────────────────────────────────────────────────────

  attr :title, :string, required: true

  attr :excerpt, :string,
    default: "Publish an article to populate this section with real content."

  @spec og_placeholder_card(map()) :: Phoenix.LiveView.Rendered.t()
  def og_placeholder_card(assigns) do
    ~H"""
    <article class="og-card">
      <div class="og-card__body">
        <div class="og-card__meta">No published articles</div>
        <h2 class="og-card__title">{@title}</h2>
        <p class="og-card__excerpt">{@excerpt}</p>
      </div>
    </article>
    """
  end

  # ── Featured Section ───────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true

  @spec og_featured_section(map()) :: Phoenix.LiveView.Rendered.t()
  def og_featured_section(assigns) do
    ~H"""
    <section class="og-section" id="featured-stories">
      <div class="og-section__header">
        <h2 class="og-section__title">Featured Stories</h2>
        <a class="og-section__link" href="#featured-stories">See all →</a>
      </div>
      <hr class="og-divider" />

      <div class="theme-components__copy-block">
        <%= if Enum.empty?(@articles) do %>
          <div class="og-card-grid">
            <.og_placeholder_card
              title="No published articles yet"
              excerpt="Publish the first article to populate Featured Stories with real content."
            />
          </div>
        <% else %>
          <div class="og-card-grid">
            <%= for article <- Enum.take(@articles, 3) do %>
              <.og_article_card article={article} site_title={@site_title} site_id={@site_id} />
            <% end %>
          </div>
        <% end %>
      </div>
    </section>
    """
  end

  # ── Latest Section ─────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :site_id, :string, required: true

  @spec og_latest_section(map()) :: Phoenix.LiveView.Rendered.t()
  def og_latest_section(assigns) do
    ~H"""
    <section class="og-section" id="latest-articles">
      <div class="og-section__header">
        <h2 class="og-section__title">Check out the latest</h2>
        <a class="og-section__link" href="#latest-articles">View all articles →</a>
      </div>

      <div class="og-card-grid">
        <%= if length(@articles) > 3 do %>
          <%= for article <- Enum.slice(@articles, 3, 3) do %>
            <.og_article_card article={article} site_title={@site_title} site_id={@site_id} />
          <% end %>
        <% else %>
          <.og_placeholder_card
            title="No published articles yet"
            excerpt="Publish more articles to populate the latest feed with real posts."
          />
        <% end %>
      </div>
    </section>
    """
  end

  # ── Footer ─────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :footer_tagline, :string, required: true
  attr :nav_links, :list, required: true
  attr :footer_links, :list, required: true
  attr :social_links, :list, required: true

  @spec og_footer(map()) :: Phoenix.LiveView.Rendered.t()
  def og_footer(assigns) do
    ~H"""
    <footer class="og-footer">
      <div class="og-footer__top">
        <div class="og-footer__brand">
          <span class="og-footer__logo">{@site_title}</span>
          <p class="og-footer__tagline">{@footer_tagline}</p>
          <div class="og-footer__social">
            <%= for social <- @social_links do %>
              <%= if social["href"] && social["href"] != "" do %>
                <a class="og-footer__social-link" href={social["href"]} target="_blank" rel="noopener">
                  {social["platform"]}
                </a>
              <% end %>
            <% end %>
          </div>
        </div>

        <div class="og-footer__columns">
          <div class="og-footer__col">
            <span class="og-footer__col-label">Explore</span>
            <%= for link <- @nav_links do %>
              <a class="og-footer__col-link" href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>

          <div class="og-footer__col">
            <span class="og-footer__col-label">More</span>
            <%= for link <- @footer_links do %>
              <a class="og-footer__col-link" href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>
        </div>
      </div>

      <p class="og-footer__copyright">
        © {Date.utc_today().year} {@site_title}. Published with
        <a href="https://autopublishai.com" target="_blank" rel="noopener">autopublishai.com</a>
      </p>
    </footer>
    """
  end

  # ── Article Detail Page ────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :slug, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true

  @spec og_article_page(map()) :: Phoenix.LiveView.Rendered.t()
  def og_article_page(assigns) do
    article = Enum.find(assigns.articles, fn a -> a.slug == assigns.slug end)
    assigns = assign(assigns, :article, article)

    ~H"""
    <div class="og-article-container">
      <%= if @article do %>
        <article class="og-article">
          <header class="og-article__header">
            <a class="og-article__back" href={"/preview/#{@site_id}"}>← Back to {@config["site_title"]}</a>
            <h1 class="og-article__title">{@article.title}</h1>
            <div class="og-article__meta">
              <span class="og-article__date">{format_date(@article.inserted_at)}</span>
            </div>
          </header>

          <div class="og-article__body">
            <%= if is_binary(@article.content_html) and String.trim(@article.content_html) != "" do %>
              <%= raw(@article.content_html) %>
            <% else %>
              <%= for para <- String.split(@article.content_markdown || "", ~r/\n\n+/, trim: true) do %>
                <p>{para}</p>
              <% end %>
            <% end %>
            <%= if (is_nil(@article.content_html) or @article.content_html == "") and (is_nil(@article.content_markdown) or @article.content_markdown == "") do %>
              <p class="og-article__empty">This article is still being drafted.</p>
            <% end %>
          </div>
        </article>
      <% else %>
        <div class="og-article-notfound">
          <p>Article not found.</p>
          <a class="og-article__back" href={"/preview/#{@site_id}"}>← Return home</a>
        </div>
      <% end %>
    </div>
    """
  end

  # ── Tag / Category Page ────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :tag, :string, required: true
  attr :site_id, :string, required: true
  attr :config, :map, required: true

  @spec og_tag_page(map()) :: Phoenix.LiveView.Rendered.t()
  def og_tag_page(assigns) do
    ~H"""
    <div class="og-tag-container">
      <header class="og-tag-hero">
        <a class="og-article__back" href={"/preview/#{@site_id}"}>← {@config["site_title"]}</a>
        <h1 class="og-tag-hero__title">{String.capitalize(@tag)}</h1>
        <p class="og-tag-hero__subtitle">All articles in this category</p>
      </header>

      <section class="og-section">
        <div class="og-card-grid">
          <%= if Enum.empty?(@articles) do %>
            <.og_placeholder_card
              title="No published articles yet"
              excerpt={"Articles tagged '#{@tag}' will appear here once they are published."}
            />
          <% else %>
            <%= for article <- @articles do %>
              <.og_article_card article={article} site_title={@config["site_title"]} site_id={@site_id} />
            <% end %>
          <% end %>
        </div>
      </section>
    </div>
    """
  end

  # ── Helpers ────────────────────────────────────────────────────────────────

  @spec article_card_image_url(map(), String.t(), String.t(), String.t() | nil) :: String.t()
  defp article_card_image_url(article, site_title, site_id, badge) do
    CoverImage.article_card_url(article.slug || to_string(article.id), %{
      kind: "cover",
      page: "article",
      variant: "card",
      title: article.title,
      description: article.meta_description || article.title,
      site: site_title,
      meta: badge || "ARTICLE",
      cta: "Read more",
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

  defp truncate(text, max) do
    String.slice(text, 0, max) <> "…"
  end
end
