defmodule AutopublishAiWeb.Components.TransactThemeTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Components.TransactTheme

  @spec article(map()) :: map()
  defp article(overrides) do
    Map.merge(
      %{
        id: "article-1",
        slug: "systems-story",
        title: "Systems Story",
        meta_description: "A closer look at the systems behind a publishing loop.",
        content_markdown: "Paragraph one\n\nParagraph two",
        inserted_at: ~U[2026-04-08 12:00:00Z]
      },
      overrides
    )
  end

  test "tx_article_page renders the not-found state when the slug is missing" do
    html =
      render_component(&TransactTheme.tx_article_page/1, %{
        articles: [],
        slug: "missing",
        site_title: "Synapse",
        config: %{"site_title" => "Synapse"},
        base_path: "/preview/transact/synapse"
      })

    assert html =~ "Article not found."
    assert html =~ "not available in this preview"
  end

  test "tx_article_page renders the draft placeholder and cover image url" do
    html =
      render_component(&TransactTheme.tx_article_page/1, %{
        articles: [article(%{content_markdown: nil, inserted_at: ~N[2026-04-08 12:00:00]})],
        slug: "systems-story",
        site_title: "Synapse",
        config: %{"site_title" => "Synapse", "site_tagline" => "Signals"},
        base_path: ""
      })

    assert html =~ "This article is still being drafted."
    assert html =~ "/cover/systems-story?"
    assert html =~ "Apr 8, 2026"
  end

  test "tx_tag_tiles uses the default tile catalog when no nav links are configured" do
    html = render_component(&TransactTheme.tx_tag_tiles/1, %{nav_links: [], base_path: ""})

    assert html =~ "Apps"
    assert html =~ "Fintech"
    assert html =~ ~s(href="/tags/apps")
  end

  test "tx_post_card handles nil dates and wraps tag styles" do
    html =
      render_component(&TransactTheme.tx_post_card/1, %{
        article: article(%{inserted_at: nil, meta_description: String.duplicate("a", 150)}),
        site_title: "Synapse",
        base_path: "/preview/transact/synapse",
        index: 5
      })

    assert html =~ "/cover/systems-story?"
    assert html =~ "by Editor · —"
    assert html =~ "Fintech"
    assert html =~ "tx-post-card__tag--orange"
  end
end
