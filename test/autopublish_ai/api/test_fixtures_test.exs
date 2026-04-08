defmodule AutopublishAi.Api.TestFixturesTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Api.ArticleGeneration.TestFixture, as: ArticleGenerationFixture
  alias AutopublishAi.Api.BrandKeywordResearch.TestFixture, as: BrandKeywordResearchFixture
  alias AutopublishAi.Api.BrandAnalysis.TestFixture, as: BrandAnalysisFixture

  alias AutopublishAi.Api.KeywordResearchSuggestions.TestFixture,
    as: KeywordResearchSuggestionsFixture

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.VisibilityScan.TestFixture, as: VisibilityScanFixture
  alias AutopublishAi.Api.SiteBrandIngestion.EmbeddingTestFixture, as: EmbeddingFixture
  alias AutopublishAi.Api.SiteBrandIngestion.ScraperTestFixture, as: ScraperFixture

  test "brand keyword research fixture returns page-specific keyword plans" do
    site = %Site{name: "Browser Dashboard Site"}

    assert {:ok, result} =
             BrandKeywordResearchFixture.suggest(
               site,
               %SiteBrandDocument{},
               1,
               "en-US",
               ["browser dashboard site workflow"]
             )

    assert result.seed_keywords == [
             "browser dashboard site ideas",
             "browser dashboard site opportunities"
           ]

    assert result.llm_keywords == [
             "browser dashboard site keyword research",
             "browser dashboard site search visibility",
             "browser dashboard site landing page"
           ]
  end

  test "brand keyword research fixture falls back to the site host and page features" do
    site = %Site{name: "Site", primary_domain: "dryapi.dev"}

    document = %SiteBrandDocument{
      page_title: "DryAPI",
      source_url: "https://dryapi.dev",
      content_markdown: """
      # DryAPI

      ## Core workflow

      - Inference endpoints
      - Embeddings
      - Latency controls
      """
    }

    assert {:ok, result} =
             BrandKeywordResearchFixture.suggest(site, document, 1, "en-US", [])

    assert result.seed_keywords == [
             "dryapi inference endpoints workflow",
             "dryapi inference endpoints ideas",
             "dryapi inference endpoints opportunities"
           ]

    assert result.llm_keywords == [
             "dryapi inference endpoints keyword research",
             "dryapi inference endpoints search visibility",
             "dryapi inference endpoints landing page"
           ]
  end

  test "keyword research suggestions fixture expands the seed keyword" do
    assert {:ok,
            [
              "dryapi inference endpoints pricing",
              "dryapi inference endpoints examples",
              "dryapi inference endpoints alternatives"
            ]} =
             KeywordResearchSuggestionsFixture.fetch(
               "dryapi inference endpoints workflow",
               "Google",
               "en-US"
             )
  end

  test "article generation fixture returns a structured draft payload" do
    site = %Site{id: "site-1", name: "Browser Dashboard Site"}

    article = %Article{
      id: "article-1",
      title: "Keyword Planning",
      keywords: ["blog automation"],
      target_word_count: 2_000
    }

    assert {:ok, result} =
             ArticleGenerationFixture.generate(
               %Workspace{},
               site,
               article,
               "generate_draft",
               %{"primary_keyword" => "blog automation", "keywords" => ["blog automation"]},
               "xiaomi/mimo-v2-flash"
             )

    assert result.provider == "openrouter"
    assert result.provider_model == "xiaomi/mimo-v2-flash"
    assert result.prompt_snapshot["primary_keyword"] == "blog automation"
    assert result.output["meta_title"] == article.title
    assert result.output["draft_markdown"] =~ "Generated with xiaomi/mimo-v2-flash"
  end

  test "site onboarding fixtures produce deterministic scrape and embedding payloads" do
    assert {:ok, scrape_result} = ScraperFixture.scrape("https://example.test")

    assert scrape_result.title == "Test Landing Page"

    assert scrape_result.chunks == [
             "AutoPublish AI helps agencies run managed blogs keyword research and auto-blogging.",
             "Research keywords. Generate articles. Publish automatically."
           ]

    assert {:ok, embeddings} = EmbeddingFixture.embed_chunks(["first chunk", "second chunk"])

    assert length(embeddings) == 2
    assert length(List.first(embeddings)) == 3_072
  end

  test "brand analysis fixture summarizes article keywords and defaults the voice" do
    site = %Site{name: "Managed Blog", brand_voice: nil}
    workspace = %Workspace{}
    document = %SiteBrandDocument{}

    assert {:ok, result} =
             BrandAnalysisFixture.analyze(
               site,
               document,
               [
                 %{title: "Keyword Planning", keywords: ["seo", "seo", "content ops"]},
                 %{title: "Workflow Notes", keywords: ["content ops", ""]}
               ],
               workspace
             )

    assert result["summary"] == "Analyzed 2 article(s) for site voice and content direction."
    assert result["brand_voice"] == "Clear and helpful"

    assert result["top_keywords"] == [
             %{"keyword" => "content ops", "count" => 2},
             %{"keyword" => "seo", "count" => 2}
           ]
  end

  test "visibility scan fixture returns the canonical combined scan payload" do
    site = %Site{name: "Managed Blog", primary_domain: "example.com"}
    workspace = %Workspace{}
    document = %SiteBrandDocument{}

    project = %VisibilityProject{
      brand_domain: "example.com",
      locale: "en-US",
      keywords: ["managed blog"],
      competitor_domains: []
    }

    assert {:ok, result} =
             VisibilityScanFixture.analyze(
               site,
               document,
               [%{title: "Visibility", keywords: ["seo"]}],
               project,
               %{"query" => "  AI model API  "},
               workspace
             )

    assert result["scan_mode"] == "combined_runs"
    assert result["scan_query"] == "AI model API"
    assert result["latest_score"] == 72.5
    assert result["share_of_voice"] == 0.31

    assert result["recommendations"] == [
             "Increase schema coverage",
             "Improve FAQ snippets"
           ]

    assert length(result["scan_runs"]) == 6
    assert length(result["platform_breakdown"]) == 3
    assert length(result["citations"]) == 3
  end
end
