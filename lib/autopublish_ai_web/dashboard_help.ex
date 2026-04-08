defmodule AutopublishAiWeb.DashboardHelp do
  @moduledoc false

  @base_url Application.compile_env!(:autopublish_ai, [:knowledge_center, :base_url])

  @spec article_path(atom()) :: String.t()
  def article_path(page) do
    case page do
      :overview -> "/en/docs/dashboard/overview"
      :sites -> "/en/docs/dashboard/sites"
      :new_site -> "/en/docs/dashboard/add-site"
      :site_detail -> "/en/docs/dashboard/site-settings"
      :keyword_research -> "/en/docs/dashboard/keyword-research"
      :site_keyword_research -> article_path(:keyword_research)
      :articles -> "/en/docs/dashboard/articles"
      :site_articles -> article_path(:articles)
      :new_article -> "/en/docs/dashboard/new-article"
      :site_new_article -> article_path(:new_article)
      :article_detail -> "/en/docs/dashboard/article-editor"
      :site_article_detail -> article_path(:article_detail)
      :youtube_to_blog -> "/en/docs/dashboard/youtube-to-blog"
      :site_youtube_to_blog -> article_path(:youtube_to_blog)
      :auto_blogging -> "/en/docs/dashboard/auto-blogging"
      :site_auto_blogging -> article_path(:auto_blogging)
      :ai_visibility -> "/en/docs/dashboard/ai-visibility"
      :site_ai_visibility -> article_path(:ai_visibility)
      :analytics -> "/en/docs/dashboard/analytics"
      :site_analytics -> article_path(:analytics)
      :brand_analysis -> "/en/docs/dashboard/brand-analysis"
      :site_brand_analysis -> article_path(:brand_analysis)
      :site_inspector -> "/en/docs/dashboard/site-inspector"
      :site_site_inspector -> article_path(:site_inspector)
      :micro_tools -> "/en/docs/dashboard/micro-tools"
      :site_micro_tools -> article_path(:micro_tools)
      :micro_tool_detail -> article_path(:micro_tools)
      :site_micro_tool_detail -> article_path(:micro_tools)
      :integrations -> "/en/docs/dashboard/integrations"
      :site_integrations -> article_path(:integrations)
      :integration_detail -> article_path(:integrations)
      :site_integration_detail -> article_path(:integrations)
      :bulk_generate -> "/en/docs/dashboard/bulk-generate"
      :site_bulk_generate -> article_path(:bulk_generate)
      :site_domains -> "/en/docs/dashboard/domains"
      :billing -> "/en/docs/dashboard/billing"
      :team -> "/en/docs/dashboard/team"
      :settings -> "/en/docs/dashboard/settings"
      other -> raise("knowledge center article path is not mapped for #{inspect(other)}")
    end
  end

  @spec article_url(atom()) :: String.t()
  def article_url(page), do: @base_url <> article_path(page)
end
