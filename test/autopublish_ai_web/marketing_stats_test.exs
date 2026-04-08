defmodule AutopublishAiWeb.MarketingStatsTest do
  use AutopublishAi.DataCase, async: false

  alias AutopublishAi.Cache
  alias AutopublishAiWeb.MarketingStats

  setup do
    Cache.reset_local(:public)
    :ok
  end

  test "fetch returns zero stats for an empty database and caches the result" do
    stats = MarketingStats.fetch()
    cached_stats = MarketingStats.fetch()

    assert Map.keys(stats) == [
             :workspace_count,
             :user_count,
             :active_site_count,
             :published_article_count,
             :published_this_month_count,
             :published_last_month_count,
             :sites_launched_this_month_count,
             :sites_launched_last_month_count
           ]

    assert Enum.all?(Map.values(stats), &is_integer/1)
    assert Enum.all?(Map.values(stats), &(&1 >= 0))

    assert cached_stats == stats
  end

  test "hero copy formats counts and month-over-month deltas" do
    stats = %{
      workspace_count: 1_234,
      user_count: 12_345,
      active_site_count: 9,
      published_article_count: 10_001,
      published_this_month_count: 12,
      published_last_month_count: 5,
      sites_launched_this_month_count: 2,
      sites_launched_last_month_count: 4
    }

    assert MarketingStats.hero_social_proof(stats) ==
             "1,234 active workspaces publishing with AutoPublish AI"

    assert MarketingStats.hero_avatar_badge(stats) == "+1.2k"
    assert MarketingStats.hero_avatar_badge(%{workspace_count: 10_500}) == "+10k"

    assert MarketingStats.hero_proof_pills(stats) == [
             %{value: "1,234", label: "workspaces"},
             %{value: "9", label: "managed sites"},
             %{value: "10,001", label: "published articles"}
           ]

    assert MarketingStats.hero_outcomes(stats) == [
             %{
               label: "Published this month",
               value: "12",
               trend: "+7 vs last month",
               note: "articles pushed live from the shared publishing queue"
             },
             %{
               label: "Sites launched this month",
               value: "2",
               trend: "-2 vs last month",
               note: "managed blogs connected and ready to publish"
             },
             %{
               label: "Live client sites",
               value: "9",
               trend: "10,001 articles currently live",
               note: "active managed blogs serving content right now"
             }
           ]

    assert MarketingStats.landing_cta_note(stats) ==
             "10,001 published articles across 9 managed sites and 12,345 users."
  end
end
