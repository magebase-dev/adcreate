defmodule AutopublishAiWeb.SEOTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Cache
  alias AutopublishAiWeb.SEO

  setup do
    Cache.reset_local(:public)
    :ok
  end

  test "public settings expose the canonical marketing route list and default description" do
    assert SEO.site_name() == "AutoPublish AI"

    assert SEO.default_description() ==
             "AutoPublish AI helps you research, draft, optimize, publish, and monitor AI-assisted content."

    assert "/pricing" in SEO.public_routes()
    assert "/blog" in SEO.public_routes()
    assert "/term-of-use" in SEO.public_routes()
  end

  test "build_meta normalizes article metadata, canonical urls, and JSON-LD" do
    meta =
      SEO.build_meta(
        %{
          page_title: " Search Visibility Roadmap ",
          description: "   ",
          page: :blog_post,
          current_url:
            "https://autopublishai.com/blog/search-visibility-roadmap?utm_source=test#top",
          og_image: "/images/custom-og.svg",
          og_site_name: "AutoPublish AI",
          lang: "en",
          robots: "noindex",
          published_at: ~N[2026-03-30 12:00:00],
          updated_at: ~U[2026-04-01 12:00:00Z]
        },
        %{}
      )

    assert meta.title == "Search Visibility Roadmap"

    assert meta.description ==
             "AutoPublish AI helps you research, draft, optimize, publish, and monitor AI-assisted content."

    assert meta.canonical_url == "https://autopublishai.com/blog/search-visibility-roadmap"
    assert meta.lang == "en"
    assert meta.robots == "noindex"
    assert meta.site_name == "AutoPublish AI"
    assert meta.site_url == "https://autopublishai.com"
    assert meta.page_type == :article
    assert meta.og_image == "https://autopublishai.com/images/custom-og.svg"
    assert meta.og.type == "article"
    assert meta.twitter.card == "summary_large_image"
    assert length(meta.json_ld) == 3

    article_schema = Enum.at(meta.json_ld, 1)
    assert article_schema["@type"] == "Article"
    assert article_schema["datePublished"] == "2026-03-30T12:00:00Z"
    assert article_schema["dateModified"] == "2026-04-01T12:00:00Z"
  end

  test "build_meta falls back to the default website schema and og image" do
    meta =
      SEO.build_meta(
        %{
          title: "Launch faster",
          page: :landing,
          current_url: "https://autopublishai.com/?utm_source=test",
          template: "dashboard"
        },
        %{}
      )

    assert meta.title == "Launch faster"
    assert meta.page_type == :web_page
    assert meta.description == SEO.default_description()
    assert meta.og.type == "website"
    assert meta.og_image == "https://autopublishai.com/images/hero-illustration.svg"
    assert length(meta.json_ld) == 2
  end
end
