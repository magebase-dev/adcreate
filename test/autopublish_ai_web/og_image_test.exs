defmodule AutopublishAiWeb.OgImageTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.OgImage

  test "public_url builds landing marketing og urls" do
    url =
      OgImage.public_url(%{
        page: :landing,
        title: "Launch faster",
        page_description: "Automated publishing",
        hero: %{"eyebrow" => "Landing"},
        hero_note: "Social proof",
        hero_primary: %{"label" => "Start free"},
        template: "landing",
        canonical_url: "https://autopublishai.com/"
      })

    assert url =~ "https://autopublishai.com/og/landing?"
    assert url =~ "kind=marketing"
    assert url =~ "page=landing"
    assert url =~ "variant=landing"
    assert url =~ "slug=landing"
    assert url =~ "meta=Social+proof"
    assert url =~ "cta=Start+free"
  end

  test "public_url builds blog og urls for blog posts" do
    url =
      OgImage.public_url(%{
        page: :blog_post,
        title: "Content ops",
        page_description: "A blog post",
        hero: %{},
        template: "paper",
        canonical_url: "https://autopublishai.com/blog/content-ops"
      })

    assert url =~ "kind=blog"
    assert url =~ "page=blog_post"
    assert url =~ "variant=blog-post"
    assert url =~ "slug=blog-post"
    assert url =~ "meta=AutoPublish+AI+Blog"
  end

  test "theme_url builds theme preview og urls" do
    url =
      OgImage.theme_url("https://autopublishai.com/preview/site-1", "organic", %{
        page: "article",
        title: "Article title",
        description: "Article description",
        eyebrow: "Organic Theme",
        meta: "Mar 30, 2026",
        site: "Organic Bloom",
        cta: "Subscribe"
      })

    assert url =~ "kind=theme"
    assert url =~ "theme=organic"
    assert url =~ "slug=organic"
    assert url =~ "page=article"
    assert url =~ "variant=theme"
    assert url =~ "site=Organic+Bloom"
    assert url =~ "cta=Subscribe"
  end

  test "public_url covers alternate marketing variants and micro tool details" do
    pricing_url =
      OgImage.public_url(%{
        page: :pricing,
        title: "Pricing",
        page_description: "Plans",
        template: "dashboard",
        canonical_url: "https://autopublishai.com/pricing",
        hero: %{},
        hero_primary: %{"label" => "Start free"}
      })

    assert pricing_url =~ "kind=marketing"
    assert pricing_url =~ "variant=product"
    assert pricing_url =~ "slug=pricing"
    assert pricing_url =~ "meta=Dashboard"

    micro_tool_url =
      OgImage.public_url(%{
        page: :micro_tool_detail,
        title: "Micro Tool",
        page_description: "Tool",
        template: "grid",
        canonical_url: "https://autopublishai.com/micro-tools",
        hero: %{},
        hero_primary: %{"label" => "Use it"}
      })

    assert micro_tool_url =~ "kind=marketing"
    assert micro_tool_url =~ "variant=grid"
    assert micro_tool_url =~ "slug=micro-tool"
    assert micro_tool_url =~ "meta=Micro+Tool"
    assert micro_tool_url =~ "cta=Use+it"
  end

  test "article_card_url encodes optional fields and omits blank values" do
    url =
      OgImage.article_card_url("search-visibility-roadmap", %{
        title: "Search Visibility Roadmap",
        description: "A practical roadmap.",
        site: "Organic Bloom",
        meta: "Preview article",
        seed: "seed-1",
        site_id: "site-1"
      })

    assert url =~ "/og/search-visibility-roadmap?"
    assert url =~ "kind=article"
    assert url =~ "variant=card"
    assert url =~ "seed=seed-1"
    assert url =~ "site_id=site-1"
    refute url =~ "cta="
  end

  test "public_url raises for unsupported pages and invalid canonical urls" do
    assert_raise RuntimeError, ~r/unsupported public OG page: :not_supported/, fn ->
      OgImage.public_url(%{
        page: :not_supported,
        title: "Unsupported",
        page_description: "Unsupported",
        canonical_url: "https://autopublishai.com/unsupported"
      })
    end

    assert_raise RuntimeError, ~r/canonical_url is required to build OG image URLs/, fn ->
      OgImage.public_url(%{
        page: :landing,
        title: "Launch faster",
        page_description: "Automated publishing",
        canonical_url: "/",
        hero: %{}
      })
    end
  end
end
