defmodule AutopublishAiWeb.MarketingStats do
  @moduledoc "Cached public-facing usage stats derived from live database counts."

  import Ecto.Query

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Cache
  alias AutopublishAi.Repo

  @cache_key {:marketing_stats, "marketing-stats-v2"}
  @cache_ttl_ms :timer.minutes(10)

  @type t :: %{
          workspace_count: non_neg_integer(),
          user_count: non_neg_integer(),
          active_site_count: non_neg_integer(),
          published_article_count: non_neg_integer(),
          published_this_month_count: non_neg_integer(),
          published_last_month_count: non_neg_integer(),
          sites_launched_this_month_count: non_neg_integer(),
          sites_launched_last_month_count: non_neg_integer()
        }

  @spec fetch() :: t()
  def fetch do
    Cache.fetch_local(:public, @cache_key, @cache_ttl_ms, &load_stats/0)
  end

  @spec hero_social_proof(t()) :: String.t()
  def hero_social_proof(stats \\ fetch()) do
    "#{format_count(stats.workspace_count)} active workspaces publishing with AutoPublish AI"
  end

  @spec hero_avatar_badge(t()) :: String.t()
  def hero_avatar_badge(stats \\ fetch()) do
    "+#{format_compact_count(stats.workspace_count)}"
  end

  @spec hero_proof_pills(t()) :: [map()]
  def hero_proof_pills(stats \\ fetch()) do
    [
      %{value: format_count(stats.workspace_count), label: "workspaces"},
      %{value: format_count(stats.active_site_count), label: "managed sites"},
      %{value: format_count(stats.published_article_count), label: "published articles"}
    ]
  end

  @spec hero_outcomes(t()) :: [map()]
  def hero_outcomes(stats \\ fetch()) do
    [
      %{
        label: "Published this month",
        value: format_count(stats.published_this_month_count),
        trend:
          month_delta_copy(stats.published_this_month_count, stats.published_last_month_count),
        note: "articles pushed live from the shared publishing queue"
      },
      %{
        label: "Sites launched this month",
        value: format_count(stats.sites_launched_this_month_count),
        trend:
          month_delta_copy(
            stats.sites_launched_this_month_count,
            stats.sites_launched_last_month_count
          ),
        note: "managed blogs connected and ready to publish"
      },
      %{
        label: "Live client sites",
        value: format_count(stats.active_site_count),
        trend: "#{format_count(stats.published_article_count)} articles currently live",
        note: "active managed blogs serving content right now"
      }
    ]
  end

  @spec landing_cta_note(t()) :: String.t()
  def landing_cta_note(stats \\ fetch()) do
    "#{format_count(stats.published_article_count)} published articles across #{format_count(stats.active_site_count)} managed sites and #{format_count(stats.user_count)} users."
  end

  @spec load_stats() :: t()
  defp load_stats do
    {current_month_start, next_month_start, previous_month_start} = month_boundaries()

    %{
      workspace_count: Repo.aggregate(Workspace, :count, :id),
      user_count: Repo.aggregate(User, :count, :id),
      active_site_count:
        Repo.aggregate(from(site in Site, where: site.status == "active"), :count, :id),
      published_article_count:
        Repo.aggregate(
          from(article in Article,
            where: article.status == "published" or not is_nil(article.published_at)
          ),
          :count,
          :id
        ),
      published_this_month_count:
        Repo.aggregate(
          from(article in Article,
            where:
              (article.status == "published" or not is_nil(article.published_at)) and
                article.published_at >= ^current_month_start and
                article.published_at < ^next_month_start
          ),
          :count,
          :id
        ),
      published_last_month_count:
        Repo.aggregate(
          from(article in Article,
            where:
              (article.status == "published" or not is_nil(article.published_at)) and
                article.published_at >= ^previous_month_start and
                article.published_at < ^current_month_start
          ),
          :count,
          :id
        ),
      sites_launched_this_month_count:
        Repo.aggregate(
          from(site in Site,
            where:
              site.inserted_at >= ^current_month_start and site.inserted_at < ^next_month_start
          ),
          :count,
          :id
        ),
      sites_launched_last_month_count:
        Repo.aggregate(
          from(site in Site,
            where:
              site.inserted_at >= ^previous_month_start and
                site.inserted_at < ^current_month_start
          ),
          :count,
          :id
        )
    }
  end

  @spec month_boundaries() :: {DateTime.t(), DateTime.t(), DateTime.t()}
  defp month_boundaries do
    today = Date.utc_today()

    current_month_start =
      Date.new!(today.year, today.month, 1) |> DateTime.new!(~T[00:00:00], "Etc/UTC")

    {next_year, next_month} =
      if today.month == 12 do
        {today.year + 1, 1}
      else
        {today.year, today.month + 1}
      end

    {previous_year, previous_month} =
      if today.month == 1 do
        {today.year - 1, 12}
      else
        {today.year, today.month - 1}
      end

    next_month_start =
      Date.new!(next_year, next_month, 1) |> DateTime.new!(~T[00:00:00], "Etc/UTC")

    previous_month_start =
      Date.new!(previous_year, previous_month, 1) |> DateTime.new!(~T[00:00:00], "Etc/UTC")

    {current_month_start, next_month_start, previous_month_start}
  end

  @spec format_count(non_neg_integer()) :: String.t()
  defp format_count(value) when is_integer(value) and value >= 0 do
    value
    |> Integer.to_string()
    |> String.reverse()
    |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
    |> String.reverse()
  end

  @spec format_compact_count(non_neg_integer()) :: String.t()
  defp format_compact_count(value) when is_integer(value) and value >= 0 and value < 1_000 do
    Integer.to_string(value)
  end

  defp format_compact_count(value) when is_integer(value) and value >= 1_000 and value < 10_000 do
    compact_decimal(value)
  end

  defp format_compact_count(value) when is_integer(value) and value >= 10_000 do
    "#{div(value, 1_000)}k"
  end

  @spec compact_decimal(non_neg_integer()) :: String.t()
  defp compact_decimal(value) do
    compact = :erlang.float_to_binary(value / 1_000, decimals: 1)

    compact
    |> String.trim_trailing("0")
    |> String.trim_trailing(".")
    |> Kernel.<>("k")
  end

  @spec month_delta_copy(non_neg_integer(), non_neg_integer()) :: String.t()
  defp month_delta_copy(current, previous) when current > previous do
    "+#{current - previous} vs last month"
  end

  defp month_delta_copy(current, previous) when current < previous do
    "-#{previous - current} vs last month"
  end

  defp month_delta_copy(_current, _previous), do: "Flat vs last month"
end
