defmodule AutopublishAiWeb.ThemeSearchTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.ThemeSearch
  alias AutopublishAiWeb.Components.ThemeSearch, as: ThemeSearchComponent

  test "build_payload includes home, navigation, and article records" do
    payload =
      ThemeSearch.build_payload(
        "organic",
        %{slug: "site-1", name: "Site One"},
        %{
          "site_title" => "Site One",
          "site_tagline" => "Editorial themes for agencies",
          "hero_title" => "Publish once, rank everywhere",
          "hero_subtitle" => "A static search surface for the preview.",
          "nav_links" => [
            %{"label" => "Docs", "href" => "/docs"},
            %{"label" => "Home", "href" => "#"}
          ]
        },
        [
          %{
            slug: "article-1",
            title: "A Practical Search Preview",
            meta_description: "A short article about search.",
            content_markdown: "Search feels fast when the backend is static."
          }
        ],
        "/preview/site-1"
      )

    assert payload[:theme] == "organic"
    assert payload[:title] == "Search Organic articles"
    assert payload[:root_id] == "theme-search-organic-site-1"
    assert Enum.any?(payload[:records], &(&1.kind == "home"))
    assert Enum.any?(payload[:records], &(&1.kind == "page" and &1.title == "Docs"))

    assert Enum.any?(
             payload[:records],
             &(&1.kind == "article" and &1.url == "/preview/site-1/posts/article-1")
           )

    refute Enum.any?(payload[:records], &(&1.kind == "page" and &1.title == "Home"))
  end

  test "safe_json escapes closing script tags" do
    json = ThemeSearch.safe_json(%{title: "</script>"})

    refute json =~ "</script>"
    assert json =~ "<\\/script>"
  end

  test "theme search modal renders the Lucide close icon" do
    html =
      render_component(&ThemeSearchComponent.theme_search_modal/1, %{
        theme: "organic",
        search_payload: %{
          "root_id" => "theme-search-organic-site-1",
          "theme_label" => "Organic",
          "title" => "Search Organic articles",
          "subtitle" => "A static search surface for the preview."
        }
      })

    assert html =~ "Close search"
    assert html =~ "theme-search__close-icon"
    assert html =~ "lucide-x"
  end
end
