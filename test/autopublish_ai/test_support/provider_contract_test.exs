defmodule AutopublishAi.TestSupport.ProviderContractTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace

  setup_all do
    %{
      article_generation_generate:
        Hammox.protect(
          {AutopublishAi.Api.ArticleGeneration.TestFixture, :generate, 6},
          AutopublishAi.Api.ArticleGeneration
        ),
      article_generation_gemini_generate:
        Hammox.protect(
          {AutopublishAi.Api.ArticleGeneration.GeminiTestFixture, :generate, 6},
          AutopublishAi.Api.ArticleGeneration
        ),
      brand_keyword_research_suggest:
        Hammox.protect(
          {AutopublishAi.Api.BrandKeywordResearch.TestFixture, :suggest, 5},
          AutopublishAi.Api.BrandKeywordResearch
        ),
      keyword_research_fetch:
        Hammox.protect(
          {AutopublishAi.Api.KeywordResearchSuggestions.TestFixture, :fetch, 3},
          AutopublishAi.Api.KeywordResearchSuggestions
        ),
      scraper_scrape:
        Hammox.protect(
          {AutopublishAi.Api.SiteBrandIngestion.ScraperTestFixture, :scrape, 1},
          AutopublishAi.Api.SiteBrandIngestion.Scraper
        ),
      embedding_embed_chunks:
        Hammox.protect(
          {AutopublishAi.Api.SiteBrandIngestion.EmbeddingTestFixture, :embed_chunks, 1},
          AutopublishAi.Api.SiteBrandIngestion.EmbeddingProvider
        ),
      youtube_fetch:
        Hammox.protect(
          {AutopublishAi.Api.YouTubeMetadata.TestFixture, :fetch, 1},
          AutopublishAi.Api.YouTubeMetadata
        )
    }
  end

  test "provider fixtures satisfy their behaviour contracts", context do
    workspace = %Workspace{
      name: "Acme Media",
      slug: "acme-media",
      tenant: "tenant-1",
      owner_user_id: Ecto.UUID.generate(),
      plan_key: "advanced",
      billing_interval: "monthly"
    }

    site = %Site{
      workspace_id: Ecto.UUID.generate(),
      tenant: "tenant-1",
      name: "Acme Media",
      primary_domain: "acme.example.com",
      cms_type: "wordpress",
      default_language: "en",
      region: "us",
      status: "active"
    }

    article = %Article{
      site_id: Ecto.UUID.generate(),
      tenant: "tenant-1",
      title: "SEO Workflow Guide",
      slug: "seo-workflow-guide",
      language: "en",
      status: "draft",
      source_type: "keyword",
      keywords: ["seo workflow", "content pipeline"],
      target_word_count: 800
    }

    document = %SiteBrandDocument{
      site_id: Ecto.UUID.generate(),
      source_url: "https://example.com/landing-page",
      content_markdown: "# Example landing page",
      content_text: "Example landing page content",
      status: "ready",
      chunk_count: 1,
      scraped_at: ~U[2026-03-29 00:00:00Z]
    }

    assert {:ok, _} =
             context.article_generation_generate.(
               workspace,
               site,
               article,
               "generate_draft",
               %{
                 "keywords" => ["seo workflow", "content pipeline"],
                 "primary_keyword" => "seo workflow",
                 "target_word_count" => 800
               },
               "openai/gpt-5.4"
             )

    assert {:ok, _} =
             context.article_generation_gemini_generate.(
               workspace,
               site,
               article,
               "generate_draft",
               %{
                 "keywords" => ["seo workflow", "content pipeline"],
                 "primary_keyword" => "seo workflow",
                 "target_word_count" => 800
               },
               "gemini-3-flash-preview"
             )

    assert {:ok, _} = context.brand_keyword_research_suggest.(site, document, 1, "en", [])
    assert {:ok, _} = context.keyword_research_fetch.("seo automation", "Web", "en")
    assert {:ok, _} = context.scraper_scrape.("https://example.com")
    assert {:ok, _} = context.embedding_embed_chunks.(["chunk one", "chunk two"])

    assert {:ok, _} =
             context.youtube_fetch.("https://www.youtube.com/watch?v=XzB6o4xxLQ4")
  end
end
