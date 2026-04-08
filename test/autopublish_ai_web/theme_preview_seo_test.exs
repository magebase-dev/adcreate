defmodule AutopublishAiWeb.ThemePreviewSeoTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Cache
  alias AutopublishAiWeb.ThemePreviewSeo

  setup do
    Cache.reset_local(:public)
    :ok
  end

  test "build returns home preview metadata" do
    site = %{name: "Organic Test Site"}
    config = %{"site_title" => "Organic Bloom", "site_tagline" => "Freshly Picked Content"}

    result =
      ThemePreviewSeo.build(
        "organic",
        :home,
        "/preview/site-1",
        site,
        config,
        [],
        "https://autopublishai.com/preview/site-1"
      )

    assert result.page == :blog_index
    assert result.page_title == "Organic Bloom"
    assert result.page_description == "Freshly Picked Content"
    assert result.og_image =~ "kind=theme"
    assert result.og_image =~ "theme=organic"
    assert result.og_image =~ "page=home"
  end

  test "build returns article preview metadata when the article exists" do
    site = %{name: "Organic Test Site"}

    config = %{
      "site_title" => "Organic Bloom",
      "site_tagline" => "Freshly Picked Content",
      "subscribe_cta" => "Join Newsletter"
    }

    article = %Article{
      id: "article-1",
      title: "Search Visibility Roadmap",
      slug: "search-visibility-roadmap",
      meta_description: "A practical roadmap.",
      inserted_at: ~N[2026-03-30 12:00:00]
    }

    result =
      ThemePreviewSeo.build(
        "organic",
        :article,
        "/preview/site-1/posts/search-visibility-roadmap",
        site,
        config,
        [article],
        "https://autopublishai.com/preview/site-1/posts/search-visibility-roadmap"
      )

    assert result.page == :blog_post
    assert result.page_title == "Search Visibility Roadmap · Organic Bloom"
    assert result.page_description == "A practical roadmap."
    assert result.og_image =~ "page=article"
    assert result.og_image =~ "title=Search+Visibility+Roadmap"
    assert result.og_image =~ "meta=Mar+30%2C+2026"
  end

  test "build returns tag preview metadata" do
    site = %{name: "Highway Test Site"}
    config = %{"site_title" => "Highway Dispatch", "site_tagline" => "Fast-moving coverage"}

    result =
      ThemePreviewSeo.build(
        "highway",
        :tag,
        "/preview/highway/site-1/tags/seo",
        site,
        config,
        [],
        "https://autopublishai.com/preview/highway/site-1/tags/seo"
      )

    assert result.page == :blog_index
    assert result.page_title == "Seo · Highway Dispatch"
    assert result.page_description == "Articles tagged Seo on Highway Dispatch."
    assert result.og_image =~ "theme=highway"
    assert result.og_image =~ "page=tag"
  end

  test "build supports brute and transact preview metadata" do
    Enum.each(
      [
        {"brute", "Brute Bulletin", "/preview/brute/site-1",
         "https://autopublishai.com/preview/brute/site-1"},
        {"transact", "Synapse", "/preview/transact/site-1",
         "https://autopublishai.com/preview/transact/site-1"}
      ],
      fn {theme_slug, site_title, current_path, canonical_url} ->
        result =
          ThemePreviewSeo.build(
            theme_slug,
            :home,
            current_path,
            %{name: site_title},
            %{"site_title" => site_title, "site_tagline" => "Theme preview"},
            [],
            canonical_url
          )

        assert result.page_title == site_title
        assert result.og_image =~ "theme=#{theme_slug}"
        assert result.og_image =~ "page=home"
      end
    )
  end

  test "build returns not-found preview metadata when the requested article is missing" do
    site = %{name: "Organic Test Site"}
    config = %{"site_title" => "Organic Bloom", "site_tagline" => "Freshly Picked Content"}

    result =
      ThemePreviewSeo.build(
        "organic",
        :article,
        "/preview/site-1/posts/missing",
        site,
        config,
        [],
        "https://autopublishai.com/preview/site-1/posts/missing"
      )

    assert result.page_title == "Preview not found · Organic Bloom"
    assert result.page_description == "The requested preview article was not found."
    assert result.og_image =~ "title=Preview+not+found"
    assert result.og_image =~ "meta=Preview+error"
  end

  test "build falls back to article content when the meta description is blank" do
    site = %{name: "Organic Test Site"}

    config = %{
      "site_title" => "Organic Bloom",
      "footer_tagline" => "Freshly Picked Content",
      "subscribe_cta" => "Join Newsletter"
    }

    article = %Article{
      id: "article-2",
      title: "Search Visibility Roadmap",
      slug: "search-visibility-roadmap",
      meta_description: "   ",
      content_markdown: "A practical roadmap\nfor content operations.",
      inserted_at: ~N[2026-03-30 12:00:00]
    }

    result =
      ThemePreviewSeo.build(
        "organic",
        :article,
        "/preview/site-1/posts/search-visibility-roadmap",
        site,
        config,
        [article],
        "https://autopublishai.com/preview/site-1/posts/search-visibility-roadmap"
      )

    assert result.page_title == "Search Visibility Roadmap · Organic Bloom"
    assert result.page_description == "A practical roadmap for content operations."
    assert result.og_image =~ "page=article"
    assert result.og_image =~ "meta=Mar+30%2C+2026"
  end

  test "build raises when the theme slug is unsupported" do
    assert_raise RuntimeError, ~r/unsupported preview theme: "unsupported"/, fn ->
      ThemePreviewSeo.build(
        "unsupported",
        :home,
        "/preview/site-1",
        %{name: "Organic Test Site"},
        %{"site_title" => "Organic Bloom"},
        [],
        "https://autopublishai.com/preview/site-1"
      )
    end
  end

  test "build formats preview dates for missing and month-specific timestamps" do
    site = %{name: "Organic Test Site"}
    config = %{"site_title" => "Organic Bloom", "site_tagline" => "Freshly Picked Content"}

    missing_timestamp_article = %Article{
      id: "article-nil",
      title: "Timestamp Free",
      slug: "timestamp-free",
      meta_description: nil,
      content_markdown: nil,
      inserted_at: nil,
      published_at: nil
    }

    missing_timestamp_result =
      ThemePreviewSeo.build(
        "organic",
        :article,
        "/preview/site-1/posts/timestamp-free",
        site,
        config,
        [missing_timestamp_article],
        "https://autopublishai.com/preview/site-1/posts/timestamp-free"
      )

    assert missing_timestamp_result.page_description == "Freshly Picked Content"
    assert missing_timestamp_result.og_image =~ "meta=Preview+article"

    Enum.each(
      %{
        1 => "Jan",
        2 => "Feb",
        4 => "Apr",
        5 => "May",
        6 => "Jun",
        7 => "Jul",
        8 => "Aug",
        9 => "Sep",
        10 => "Oct",
        11 => "Nov",
        12 => "Dec"
      },
      fn {month, month_abbr} ->
        article = %Article{
          id: "article-#{month}",
          title: "Month #{month}",
          slug: "month-#{month}",
          meta_description: "Month #{month}",
          inserted_at: Date.new!(2026, month, 15) |> DateTime.new!(~T[12:00:00], "Etc/UTC")
        }

        result =
          ThemePreviewSeo.build(
            "organic",
            :article,
            "/preview/site-1/posts/month-#{month}",
            site,
            config,
            [article],
            "https://autopublishai.com/preview/site-1/posts/month-#{month}"
          )

        assert result.og_image =~ "meta=#{month_abbr}+15%2C+2026"
      end
    )
  end
end
