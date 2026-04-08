defmodule AutopublishAiWeb.Components.TransactTheme do
  @moduledoc """
  HEEx components for the Transact blog theme.

  Dark magazine layout matching designs/themes/pro/transact.pen:
  - Dark home with horizontal featured carousel (4 cards × 320px), 3-col latest grid, tag tiles
  - White article page with Fraunces serif title, full-bleed hero image, author bio
  """

  use AutopublishAiWeb, :html

  alias AutopublishAiWeb.CoverImage
  import AutopublishAiWeb.Components.ThemeSearch

  attr :site_title, :string, required: true
  attr :nav_links, :list, required: true
  attr :current_path, :string, default: "/"
  attr :base_path, :string, default: ""
  attr :search_controls_id, :string, required: true
  attr :light, :boolean, default: false

  @spec tx_navbar(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_navbar(assigns) do
    ~H"""
    <nav class="tx-navbar">
      <a class="tx-navbar__logo" href={home_href(@base_path)}>{@site_title}</a>

      <div class="tx-navbar__links">
        <%= for link <- Enum.take(@nav_links, 4) do %>
          <a
            class={[
              "tx-navbar__link",
              link["href"] == @current_path && "tx-navbar__link--active"
            ]}
            href={link["href"]}
          >
            {link["label"]}
          </a>
        <% end %>
      </div>

      <div class="tx-navbar__actions">
        <.theme_search_trigger
          class="tx-navbar__search"
          label="Search"
          controls_id={@search_controls_id}
        />
        <a class="tx-navbar__button" href={~p"/auth?mode=register"}>Join</a>
      </div>
    </nav>
    """
  end

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec tx_home_page(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_home_page(assigns) do
    ~H"""
    <section class="tx-hero">
      <h1 class="tx-hero__title">{@config["hero_title"] || @site_title}</h1>
      <p class="tx-hero__subtitle">
        {@config["hero_subtitle"] || @config["site_tagline"] || @site_title}
      </p>
      <form class="tx-hero__form" action={~p"/auth"} method="get">
        <input type="email" name="email" placeholder="Your email address" required />
        <button type="submit">{@config["subscribe_cta"] || "Subscribe"}</button>
      </form>
    </section>

    <main class="tx-home">
      <%# Featured posts carousel %>
      <section class="tx-section">
        <div class="tx-section__head">
          <h2>Featured Posts</h2>
          <div class="tx-nav-arrows">
            <button type="button" class="tx-nav-arrow" aria-label="Previous">‹</button>
            <button type="button" class="tx-nav-arrow" aria-label="Next">›</button>
          </div>
        </div>

        <div class="tx-featured-carousel">
          <%= if Enum.empty?(@articles) do %>
            <.tx_feat_placeholder />
          <% else %>
            <%= for {article, index} <- Enum.with_index(Enum.take(@articles, 4)) do %>
              <.tx_feat_card article={article} site_title={@site_title} base_path={@base_path} index={index} />
            <% end %>
          <% end %>
        </div>
      </section>

      <%# Latest posts 3-column grid %>
      <section class="tx-section">
        <div class="tx-section__head">
          <h2>Latest Posts</h2>
        </div>

        <div class="tx-latest-grid">
          <%= if Enum.empty?(@articles) do %>
            <.tx_post_placeholder title="No published articles yet" body="Publish the first article." />
          <% else %>
            <%= for {article, index} <- Enum.with_index(Enum.drop(@articles, 0)) do %>
              <.tx_post_card article={article} site_title={@site_title} base_path={@base_path} index={index} />
            <% end %>
          <% end %>
        </div>

        <div class="tx-load-more-row">
          <button type="button" class="tx-load-more-btn">Load more</button>
        </div>
      </section>

      <%# Popular tag tiles %>
      <section class="tx-section">
        <div class="tx-section__head">
          <h2>Popular Tags</h2>
        </div>
        <.tx_tag_tiles nav_links={@config["nav_links"] || []} base_path={@base_path} />
      </section>
    </main>
    """
  end

  # ── Featured carousel card ────────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :base_path, :string, default: ""
  attr :index, :integer, default: 0

  @spec tx_feat_card(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_feat_card(assigns) do
    ~H"""
    <a class="tx-feat-card" href={post_href(@base_path, @article.slug)}>
      <div class="tx-feat-card__bg"></div>
      <div class="tx-feat-card__overlay"></div>
      <div class="tx-feat-card__content">
        <div class="tx-feat-card__tags">
          <span class="tx-feat-card__tag">
            {if @index == 0, do: "Featured", else: "Article"}
          </span>
        </div>
        <div class="tx-feat-card__title">{truncate(@article.title, 90)}</div>
        <div class="tx-feat-card__author">
          <div class="tx-feat-card__avatar"></div>
          <span class="tx-feat-card__author-name">by Editor · {format_date(@article.inserted_at)}</span>
        </div>
      </div>
    </a>
    """
  end

  @spec tx_feat_placeholder(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_feat_placeholder(assigns) do
    ~H"""
    <div class="tx-feat-card">
      <div class="tx-feat-card__bg"></div>
      <div class="tx-feat-card__overlay"></div>
      <div class="tx-feat-card__content">
        <div class="tx-feat-card__tags"><span class="tx-feat-card__tag">Empty</span></div>
        <div class="tx-feat-card__title">No published articles yet</div>
      </div>
    </div>
    """
  end

  # ── Latest post card ──────────────────────────────────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :base_path, :string, default: ""
  attr :index, :integer, default: 0

  @spec tx_post_card(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_post_card(assigns) do
    assigns = assign(assigns, :tag_class, post_tag_class(assigns.index))

    ~H"""
    <article class="tx-post-card">
      <img
        class="tx-post-card__img"
        src={article_card_image_url(@article, @site_title, @index)}
        alt={@article.title}
        loading="lazy"
      />
      <div class="tx-post-card__body">
        <div class="tx-post-card__tags">
          <span class={"tx-post-card__tag #{@tag_class}"}>
            {card_label(@index)}
          </span>
        </div>
        <h3 class="tx-post-card__title">
          <a href={post_href(@base_path, @article.slug)}>{@article.title}</a>
        </h3>
        <p class="tx-post-card__excerpt">
          {truncate(@article.meta_description || @article.title, 130)}
        </p>
        <div class="tx-post-card__author">
          <div class="tx-post-card__avatar"></div>
          <span class="tx-post-card__author-name">by Editor · {format_date(@article.inserted_at)}</span>
        </div>
      </div>
    </article>
    """
  end

  attr :title, :string, required: true
  attr :body, :string, required: true

  @spec tx_post_placeholder(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_post_placeholder(assigns) do
    ~H"""
    <article class="tx-post-card tx-post-card--placeholder">
      <div class="tx-post-card__body">
        <div class="tx-post-card__tags"><span class="tx-post-card__tag">Empty</span></div>
        <h3 class="tx-post-card__title">{@title}</h3>
        <p class="tx-post-card__excerpt">{@body}</p>
      </div>
    </article>
    """
  end

  # ── Tag tiles ─────────────────────────────────────────────────────────────

  attr :nav_links, :list, required: true
  attr :base_path, :string, default: ""

  @spec tx_tag_tiles(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_tag_tiles(assigns) do
    default_tiles = [
      {"Apps", "4 posts"},
      {"AI", "4 posts"},
      {"VR", "3 posts"},
      {"Apple", "3 posts"},
      {"Google", "3 posts"},
      {"Fintech", "2 posts"}
    ]

    tiles =
      if Enum.empty?(assigns.nav_links) do
        default_tiles
      else
        Enum.map(assigns.nav_links, fn link -> {link["label"], "posts"} end)
      end

    assigns = assign(assigns, :tiles, tiles)

    ~H"""
    <div class="tx-tag-tiles">
      <%= for {label, count} <- @tiles do %>
        <a class="tx-tag-tile" href={tag_href(@base_path, label)}>
          <div class="tx-tag-tile__bg"></div>
          <span class="tx-tag-tile__label">{label}</span>
          <span class="tx-tag-tile__count">{count}</span>
        </a>
      <% end %>
    </div>
    """
  end

  # ── Footer ────────────────────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :footer_tagline, :string, required: true
  attr :nav_links, :list, required: true
  attr :footer_links, :list, required: true
  attr :social_links, :list, required: true

  @spec tx_footer(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_footer(assigns) do
    ~H"""
    <footer class="tx-footer">
      <div class="tx-footer__inner">
        <div>
          <p class="tx-footer__brand">{@site_title}</p>
          <p class="tx-footer__tagline">{@footer_tagline}</p>
        </div>

        <div class="tx-footer__columns">
          <div class="tx-footer__col">
            <h3>Sections</h3>
            <%= for link <- @nav_links do %>
              <a href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>
          <div class="tx-footer__col">
            <h3>More</h3>
            <%= for link <- @footer_links do %>
              <a href={link["href"]}>{link["label"]}</a>
            <% end %>
          </div>
          <div class="tx-footer__col">
            <h3>Follow</h3>
            <%= for social <- @social_links do %>
              <%= if social["href"] && social["href"] != "" do %>
                <a href={social["href"]} target="_blank" rel="noopener">{social["platform"]}</a>
              <% end %>
            <% end %>
          </div>
        </div>
      </div>
      <p class="tx-footer__bottom">© {Date.utc_today().year} {@site_title}. Published with AutoPublish AI.</p>
    </footer>
    """
  end

  # ── Article page (white) ──────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :slug, :string, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec tx_article_page(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_article_page(assigns) do
    article = Enum.find(assigns.articles, fn item -> item.slug == assigns.slug end)
    assigns = assign(assigns, :article, article)

    ~H"""
    <%= if @article do %>
      <%# Breadcrumb tags %>
      <div class="tx-article-breadcrumbs">
        <a class="tx-breadcrumb-tag" href={home_href(@base_path)}>Home</a>
        <span class="tx-breadcrumb-tag">Article</span>
      </div>

      <%# Article header %>
      <header class="tx-article-header">
        <a class="tx-article__back" href={home_href(@base_path)}>← {@config["site_title"] || @site_title}</a>
        <h1 class="tx-article__title">{@article.title}</h1>
        <div class="tx-article__meta-row">
          <div class="tx-article__meta-avatar"></div>
          <span>by Editor</span>
          <span>·</span>
          <span>{format_date(@article.inserted_at)}</span>
          <span>·</span>
          <span>5 min read</span>
        </div>
        <%= if @article.meta_description do %>
          <p class="tx-article__excerpt-para">{@article.meta_description}</p>
        <% end %>
      </header>

      <%# Full-bleed hero image %>
      <img
        class="tx-article__hero-img"
        src={article_card_image_url(@article, @site_title, 0)}
        alt={@article.title}
      />

      <%# Article body %>
      <div class="tx-article__body">
        <%= for paragraph <- article_paragraphs(@article) do %>
          <p>{paragraph}</p>
        <% end %>
      </div>

      <%# Author bio %>
      <div class="tx-article__author-bio">
        <div class="tx-article__author-bio-avatar"></div>
        <div>
          <p class="tx-article__author-bio-name">Editor</p>
          <p class="tx-article__author-bio-desc">
            {@config["site_tagline"] || "Contributing editor at " <> (@config["site_title"] || @site_title)}
          </p>
        </div>
      </div>
    <% else %>
      <div class="tx-article-header">
        <h1 class="tx-article__title">Article not found.</h1>
        <p>The requested article is not available in this preview.</p>
      </div>
    <% end %>
    """
  end

  # ── Tag page ──────────────────────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :tag, :string, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec tx_tag_page(map()) :: Phoenix.LiveView.Rendered.t()
  def tx_tag_page(assigns) do
    ~H"""
    <section class="tx-tag-hero">
      <p class="tx-tag-hero__eyebrow">Tag archive</p>
      <h1 class="tx-tag-hero__title">{String.capitalize(@tag)}</h1>
    </section>

    <main class="tx-home">
      <div class="tx-latest-grid">
        <%= if Enum.empty?(@articles) do %>
          <.tx_post_placeholder
            title="No published articles yet"
            body={"Articles tagged '#{@tag}' will appear here once they are published."}
          />
        <% else %>
          <%= for {article, index} <- Enum.with_index(@articles) do %>
            <.tx_post_card article={article} site_title={@site_title} base_path={@base_path} index={index} />
          <% end %>
        <% end %>
      </div>

      <section class="tx-section">
        <div class="tx-section__head">
          <h2>Popular Tags</h2>
        </div>
        <.tx_tag_tiles nav_links={@config["nav_links"] || []} base_path={@base_path} />
      </section>
    </main>
    """
  end

  # ── Private helpers ───────────────────────────────────────────────────────

  @spec article_card_image_url(map(), String.t(), non_neg_integer()) :: String.t()
  defp article_card_image_url(article, site_title, index) do
    CoverImage.article_card_url(article.slug || to_string(article.id), %{
      kind: "cover",
      page: "article",
      variant: "card",
      title: article.title,
      description: article.meta_description || article.title,
      site: site_title,
      meta: if(index == 0, do: "Lead", else: "Story #{index + 1}"),
      cta: "Read article",
      seed: article.id || article.slug
    })
  end

  @spec home_href(String.t()) :: String.t()
  defp home_href(""), do: "/"
  defp home_href(base_path), do: base_path

  @spec post_href(String.t(), String.t()) :: String.t()
  defp post_href("", slug), do: "/posts/#{slug}"
  defp post_href(base_path, slug), do: "#{base_path}/posts/#{slug}"

  @spec tag_href(String.t(), String.t()) :: String.t()
  defp tag_href("", label), do: "/tags/#{String.downcase(label)}"
  defp tag_href(base_path, label), do: "#{base_path}/tags/#{String.downcase(label)}"

  @spec card_label(non_neg_integer()) :: String.t()
  defp card_label(index) do
    Enum.at(["Featured", "Science", "Culture", "Systems", "Design", "Fintech"], rem(index, 6))
  end

  @spec post_tag_class(non_neg_integer()) :: String.t()
  defp post_tag_class(index) do
    Enum.at(
      [
        "tx-post-card__tag--purple",
        "tx-post-card__tag--orange",
        "tx-post-card__tag--green",
        "tx-post-card__tag--purple"
      ],
      rem(index, 4)
    )
  end

  @spec article_paragraphs(map()) :: [String.t()]
  defp article_paragraphs(article) do
    content = article.content_markdown || ""

    if String.trim(content) == "" do
      ["This article is still being drafted."]
    else
      content
      |> String.replace(~r/^#+\s*/m, "")
      |> String.split(~r/\n\n+/, trim: true)
    end
  end

  @spec format_date(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_date(nil), do: "—"

  defp format_date(%DateTime{} = dt) do
    "#{month_abbr(dt.month)} #{dt.day}, #{dt.year}"
  end

  defp format_date(%NaiveDateTime{} = dt) do
    "#{month_abbr(dt.month)} #{dt.day}, #{dt.year}"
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
  defp truncate(nil, _max), do: ""
  defp truncate(text, max) when byte_size(text) <= max, do: text
  defp truncate(text, max), do: String.slice(text, 0, max) <> "…"
end
