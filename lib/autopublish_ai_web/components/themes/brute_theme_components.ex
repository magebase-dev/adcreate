defmodule AutopublishAiWeb.Components.BruteTheme do
  @moduledoc """
  HEEx components for the Brute blog theme.

  Editorial magazine layout with teal background, cream hero, featured carousel,
  latest posts 3-column grid, tag tiles, and clean typography using Inter + Fraunces.
  Matches designs/themes/pro/brute.pen.
  """

  use AutopublishAiWeb, :html

  alias AutopublishAiWeb.CoverImage
  import AutopublishAiWeb.Components.ThemeSearch

  # ── Navbar ───────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :nav_links, :list, required: true
  attr :current_path, :string, default: "/"
  attr :base_path, :string, default: ""
  attr :search_controls_id, :string, required: true

  @spec bt_navbar(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_navbar(assigns) do
    ~H"""
    <nav class="bt-navbar">
      <a class="bt-navbar__logo" href={home_href(@base_path)}>{@site_title}</a>

      <div class="bt-navbar__links">
        <%= for link <- Enum.take(@nav_links, 4) do %>
          <a
            class={["bt-navbar__link", link["href"] == @current_path && "bt-navbar__link--active"]}
            href={link["href"]}
          >
            {link["label"]}
          </a>
        <% end %>
      </div>

      <div class="bt-navbar__actions">
        <.theme_search_trigger
          class="bt-navbar__search"
          label="⌕ Search"
          controls_id={@search_controls_id}
        />
        <a class="bt-navbar__join" href={~p"/auth?mode=register"}>Join</a>
      </div>
    </nav>
    """
  end

  # ── Home page ─────────────────────────────────────────────

  attr :articles, :list, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec bt_home_page(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_home_page(assigns) do
    ~H"""
    <%# Hero — centered email subscribe banner %>
    <section class="bt-hero">
      <h1 class="bt-hero__title">{@config["hero_title"] || @site_title}</h1>
      <p class="bt-hero__sub">
        {@config["hero_subtitle"] || @config["site_tagline"] || "Your source for tech culture and ideas."}
      </p>
      <form class="bt-hero__form" method="get" action={~p"/auth"}>
        <input type="email" name="email" placeholder="Your email address" required />
        <button type="submit">{@config["subscribe_cta"] || "Subscribe"}</button>
      </form>
    </section>

    <%# Featured Posts carousel %>
    <section class="bt-section">
      <div class="bt-section__header">
        <h2 class="bt-section__title">Featured Posts</h2>
        <div class="bt-arrows">
          <button
            type="button"
            class="bt-arrow"
            aria-label="Scroll left"
            onclick="this.closest('.bt-section').querySelector('.bt-featured-carousel').scrollBy({left:-336,behavior:'smooth'})"
          >
            ‹
          </button>
          <button
            type="button"
            class="bt-arrow"
            aria-label="Scroll right"
            onclick="this.closest('.bt-section').querySelector('.bt-featured-carousel').scrollBy({left:336,behavior:'smooth'})"
          >
            ›
          </button>
        </div>
      </div>

      <div class="bt-featured-carousel" id="bt-feat-carousel">
        <%= if Enum.empty?(@articles) do %>
          <.bt_feat_placeholder />
        <% else %>
          <%= for {article, idx} <- Enum.with_index(Enum.take(@articles, 8)) do %>
            <.bt_feat_card article={article} site_title={@site_title} base_path={@base_path} index={idx} />
          <% end %>
        <% end %>
      </div>
    </section>

    <%# Latest Posts 3-column grid %>
    <section class="bt-section">
      <div class="bt-section__header">
        <h2 class="bt-section__title">Latest Posts</h2>
      </div>

      <%= if Enum.empty?(@articles) do %>
        <div class="bt-no-articles">
          <h3>No published articles yet</h3>
          <p>Publish the first article to populate this section.</p>
        </div>
      <% else %>
        <div class="bt-posts-grid">
          <%= for {article, idx} <- Enum.with_index(Enum.take(@articles, 9)) do %>
            <.bt_post_card article={article} site_title={@site_title} base_path={@base_path} index={idx} />
          <% end %>
        </div>
        <div class="bt-load-more">
          <button type="button" class="bt-load-more-btn">Load more</button>
        </div>
      <% end %>
    </section>

    <%# Meet the Authors section %>
    <section class="bt-section">
      <div class="bt-section__header">
        <h2 class="bt-section__title">Meet the Authors</h2>
      </div>
      <div class="bt-authors-row">
        <div class="bt-author-tile">
          <div class="bt-author-tile__avatar">{site_initial(@site_title)}</div>
          <div class="bt-author-tile__name">{@site_title}</div>
          <div class="bt-author-tile__count">{Enum.count(@articles)} articles</div>
        </div>
      </div>
    </section>

    <%# Popular Tags section %>
    <section class="bt-section">
      <div class="bt-section__header">
        <h2 class="bt-section__title">Popular Tags</h2>
      </div>
      <div class="bt-tag-tiles">
        <.bt_tag_tile tag="Tech" count={Enum.count(@articles)} base_path={@base_path} index={0} />
        <.bt_tag_tile tag="AI" count={max(Enum.count(@articles) - 1, 0)} base_path={@base_path} index={1} />
        <.bt_tag_tile tag="Apps" count={max(Enum.count(@articles) - 2, 0)} base_path={@base_path} index={2} />
        <.bt_tag_tile tag="Culture" count={max(Enum.count(@articles) - 3, 0)} base_path={@base_path} index={3} />
        <.bt_tag_tile tag="Science" count={max(Enum.count(@articles) - 4, 0)} base_path={@base_path} index={4} />
        <.bt_tag_tile tag="Business" count={max(Enum.count(@articles) - 5, 0)} base_path={@base_path} index={5} />
      </div>
    </section>
    """
  end

  # ── Featured card (dark gradient) ─────────────────────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :base_path, :string, default: ""
  attr :index, :integer, default: 0

  @spec bt_feat_card(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_feat_card(assigns) do
    ~H"""
    <a class="bt-feat-card" href={post_href(@base_path, @article.slug)}>
      <div class="bt-feat-card__overlay"></div>
      <div class="bt-feat-card__tags">
        <span class="bt-feat-card__tag">{feat_label(@index)}</span>
      </div>
      <h3 class="bt-feat-card__title">{@article.title}</h3>
      <div class="bt-feat-card__author">
        <span class="bt-feat-card__avatar">{site_initial(@site_title)}</span>
        <span>{@site_title} · {format_date(@article.inserted_at)}</span>
      </div>
    </a>
    """
  end

  @spec bt_feat_placeholder(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_feat_placeholder(assigns) do
    ~H"""
    <div class="bt-feat-card">
      <div class="bt-feat-card__overlay"></div>
      <div class="bt-feat-card__tags">
        <span class="bt-feat-card__tag">Coming soon</span>
      </div>
      <h3 class="bt-feat-card__title">No featured articles yet</h3>
      <div class="bt-feat-card__author">
        <span>Publish your first article to feature it here</span>
      </div>
    </div>
    """
  end

  # ── Post card (cream card for latest posts grid) ───────────

  attr :article, :map, required: true
  attr :site_title, :string, required: true
  attr :base_path, :string, default: ""
  attr :index, :integer, default: 0

  @spec bt_post_card(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_post_card(assigns) do
    assigns = assign(assigns, :label, post_label(assigns.index))

    ~H"""
    <a class="bt-post-card" href={post_href(@base_path, @article.slug)}>
      <div class="bt-post-card__img-wrap">
        <img
          class="bt-post-card__img"
          src={article_card_image_url(@article, @site_title, @label)}
          alt={@article.title}
          loading="lazy"
        />
      </div>
      <div class="bt-post-card__body">
        <span class="bt-post-card__tag">{@label}</span>
        <h3 class="bt-post-card__title">{@article.title}</h3>
        <p class="bt-post-card__meta">{format_date(@article.inserted_at)}</p>
      </div>
    </a>
    """
  end

  # ── Tag tile (dark gradient tile) ─────────────────────────

  attr :tag, :string, required: true
  attr :count, :integer, required: true
  attr :base_path, :string, default: ""
  attr :index, :integer, default: 0

  @spec bt_tag_tile(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_tag_tile(assigns) do
    ~H"""
    <a class="bt-tag-tile" href={tag_href(@base_path, @tag)} style={tag_tile_style(@index)}>
      <span class="bt-tag-tile__label">{@tag}</span>
      <span class="bt-tag-tile__count">{@count} posts</span>
    </a>
    """
  end

  # ── Footer ────────────────────────────────────────────────

  attr :site_title, :string, required: true
  attr :footer_tagline, :string, required: true
  attr :nav_links, :list, required: true
  attr :footer_links, :list, required: true
  attr :social_links, :list, required: true
  attr :dark, :boolean, default: false

  @spec bt_footer(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_footer(assigns) do
    ~H"""
    <footer class={["bt-footer", @dark && "bt-footer--dark"]}>
      <div class="bt-footer__top">
        <div class="bt-footer__brand">
          <p class="bt-footer__logo">{@site_title}</p>
          <p class="bt-footer__tagline">{@footer_tagline}</p>
        </div>

        <div class="bt-footer__cols">
          <%= if Enum.any?(@nav_links) do %>
            <div class="bt-footer__col">
              <p class="bt-footer__col-head">About</p>
              <%= for link <- Enum.take(@nav_links, 4) do %>
                <a href={link["href"]}>{link["label"]}</a>
              <% end %>
            </div>
          <% end %>

          <%= if Enum.any?(@footer_links) do %>
            <div class="bt-footer__col">
              <p class="bt-footer__col-head">Features</p>
              <%= for link <- Enum.take(@footer_links, 4) do %>
                <a href={link["href"]}>{link["label"]}</a>
              <% end %>
            </div>
          <% end %>

          <div class="bt-footer__col">
            <p class="bt-footer__col-head">Follow Us</p>
            <%= for social <- Enum.filter(@social_links, &(&1["href"] && &1["href"] != "")) do %>
              <a href={social["href"]} target="_blank" rel="noopener noreferrer">
                {social["platform"]}
              </a>
            <% end %>
          </div>
        </div>
      </div>

      <div class="bt-footer__bottom">
        <span>© {Date.utc_today().year} {@site_title}. Published with AutoPublish AI.</span>
      </div>
    </footer>
    """
  end

  # ── Article page ──────────────────────────────────────────

  attr :articles, :list, required: true
  attr :slug, :string, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec bt_article_page(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_article_page(assigns) do
    article = Enum.find(assigns.articles, fn a -> a.slug == assigns.slug end)
    assigns = assign(assigns, :article, article)

    ~H"""
    <div class="bt-article-wrap">
      <%= if @article do %>
        <div class="bt-article-header">
          <a class="bt-article-back" href={home_href(@base_path)}>← Back</a>
          <div class="bt-article-tags">
            <span class="bt-article-tag">Article</span>
          </div>
          <h1 class="bt-article-title">{@article.title}</h1>
          <div class="bt-article-meta">
            <div class="bt-article-avatar">{site_initial(@site_title)}</div>
            <div>
              <div class="bt-article-author-name">{@config["site_title"] || @site_title}</div>
              <div class="bt-article-date">{format_date(@article.inserted_at)} · 5 min read</div>
            </div>
          </div>
          <%= if @article.meta_description && @article.meta_description != "" do %>
            <p class="bt-article-excerpt">{@article.meta_description}</p>
          <% end %>
        </div>

        <img
          class="bt-article-hero-img"
          src={article_card_image_url(@article, @site_title, "Feature")}
          alt={@article.title}
        />

        <div class="bt-article-body">
          <%= for paragraph <- article_paragraphs(@article) do %>
            <p>{paragraph}</p>
          <% end %>
        </div>

        <section class="bt-section bt-article-authors">
          <div class="bt-section__header">
            <h2 class="bt-section__title">Meet the Authors</h2>
          </div>
          <div class="bt-authors-row">
            <div class="bt-author-tile">
              <div class="bt-author-tile__avatar">{site_initial(@site_title)}</div>
              <div class="bt-author-tile__name">{@site_title}</div>
              <div class="bt-author-tile__count">{Enum.count(@articles)} articles</div>
            </div>
          </div>
        </section>
      <% else %>
        <div class="bt-article-empty">
          <h1>Article not found</h1>
          <p>The requested article is not available in this preview.</p>
        </div>
      <% end %>
    </div>
    """
  end

  # ── Tag / category page ───────────────────────────────────

  attr :articles, :list, required: true
  attr :tag, :string, required: true
  attr :site_title, :string, required: true
  attr :config, :map, required: true
  attr :base_path, :string, default: ""

  @spec bt_tag_page(map()) :: Phoenix.LiveView.Rendered.t()
  def bt_tag_page(assigns) do
    ~H"""
    <div class="bt-tag-page-header">
      <h1 class="bt-tag-page-title">{String.capitalize(@tag)}</h1>
    </div>

    <div class="bt-tags-grid-wrap">
      <%= if Enum.empty?(@articles) do %>
        <div class="bt-no-articles">
          <h3>No articles yet</h3>
          <p>Articles tagged {@tag} will appear here once published.</p>
        </div>
      <% else %>
        <div class="bt-tags-grid-row">
          <%= for {article, idx} <- Enum.with_index(@articles) do %>
            <a class="bt-tag-page-card" href={post_href(@base_path, article.slug)}>
              <div class="bt-tag-page-card__img-wrap">
                <img
                  class="bt-tag-page-card__img"
                  src={article_card_image_url(article, @site_title, post_label(idx))}
                  alt={article.title}
                  loading="lazy"
                />
              </div>
              <div class="bt-tag-page-card__info">
                <span class="bt-tag-page-card__name">{article.title}</span>
                <span class="bt-tag-page-card__count">{format_date(article.inserted_at)}</span>
              </div>
            </a>
          <% end %>
        </div>
      <% end %>
    </div>
    """
  end

  # ── Private helpers ───────────────────────────────────────

  @spec article_card_image_url(map(), String.t(), String.t()) :: String.t()
  defp article_card_image_url(article, site_title, meta) do
    CoverImage.article_card_url(article.slug || to_string(article.id), %{
      kind: "cover",
      page: "article",
      variant: "card",
      title: article.title,
      description: article.meta_description || article.title,
      site: site_title,
      meta: meta,
      cta: "Read more",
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
  defp tag_href("", tag), do: "/tags/#{String.downcase(tag)}"
  defp tag_href(base_path, tag), do: "#{base_path}/tags/#{String.downcase(tag)}"

  @spec feat_label(non_neg_integer()) :: String.t()
  defp feat_label(i),
    do:
      Enum.at(
        [
          "Featured",
          "Trending",
          "Editor's Pick",
          "Must Read",
          "Top Story",
          "Spotlight",
          "Exclusive",
          "Deep Dive"
        ],
        rem(i, 8)
      )

  @spec post_label(non_neg_integer()) :: String.t()
  defp post_label(i),
    do:
      Enum.at(
        ["Tech", "AI", "Apps", "Culture", "Science", "Business", "Design", "Opinion", "Review"],
        rem(i, 9)
      )

  @spec site_initial(String.t()) :: String.t()
  defp site_initial(title), do: title |> String.first() |> String.upcase()

  @spec tag_tile_style(non_neg_integer()) :: String.t()
  defp tag_tile_style(i) do
    gradients = [
      "background: linear-gradient(135deg, #1a2a3a, #0f1a28)",
      "background: linear-gradient(135deg, #0f1a2e, #0a0f1e)",
      "background: linear-gradient(135deg, #1a0f2e, #12081e)",
      "background: linear-gradient(135deg, #1a1a2a, #0f0f1a)",
      "background: linear-gradient(135deg, #1a3020, #0f2010)",
      "background: linear-gradient(135deg, #2e2a0f, #1e1a08)"
    ]

    Enum.at(gradients, rem(i, length(gradients)))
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
      |> Enum.reject(&(String.trim(&1) == ""))
    end
  end

  @spec format_date(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_date(nil), do: "—"

  defp format_date(%DateTime{} = dt) do
    "#{month_name(dt.month)} #{dt.day}, #{dt.year}"
  end

  defp format_date(%NaiveDateTime{} = dt) do
    "#{month_name(dt.month)} #{dt.day}, #{dt.year}"
  end

  @spec month_name(1..12) :: String.t()
  defp month_name(1), do: "January"
  defp month_name(2), do: "February"
  defp month_name(3), do: "March"
  defp month_name(4), do: "April"
  defp month_name(5), do: "May"
  defp month_name(6), do: "June"
  defp month_name(7), do: "July"
  defp month_name(8), do: "August"
  defp month_name(9), do: "September"
  defp month_name(10), do: "October"
  defp month_name(11), do: "November"
  defp month_name(12), do: "December"
end
