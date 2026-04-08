defmodule AutopublishAiWeb.ThemePreviewSeo do
  @moduledoc false

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Cache
  alias AutopublishAiWeb.OgImage

  @spec build(String.t(), atom(), String.t(), map(), map(), [Article.t()], String.t()) :: map()
  def build(theme_slug, page_action, current_path, site, config, articles, canonical_url) do
    Cache.fetch_local(
      :public,
      {:theme_preview_seo, theme_slug, page_action, current_path,
       Map.get(site, :id, "preview-site"), Map.get(site, :theme_cache_version),
       article_cache_signature(articles)},
      :timer.minutes(2),
      fn ->
        do_build(theme_slug, page_action, current_path, site, config, articles, canonical_url)
      end
    )
  end

  @spec do_build(String.t(), atom(), String.t(), map(), map(), [Article.t()], String.t()) :: map()
  defp do_build(theme_slug, page_action, current_path, site, config, articles, canonical_url) do
    site_title = config["site_title"] || site.name
    site_description = config["site_tagline"] || config["footer_tagline"] || site.name

    case page_action do
      :home ->
        %{
          page: :blog_index,
          page_title: site_title,
          page_description: site_description,
          og_site_name: site_title,
          og_image:
            OgImage.theme_url(canonical_url, theme_slug, %{
              page: "home",
              title: site_title,
              description: site_description,
              eyebrow: theme_eyebrow(theme_slug),
              meta: site_description,
              site: site_title,
              cta: config["subscribe_cta"] || "Subscribe"
            })
        }

      :article ->
        article = find_article(current_path, articles)

        case article do
          %Article{} ->
            description = article_description(article, site_description)

            %{
              page: :blog_post,
              page_title: "#{article.title} · #{site_title}",
              page_description: description,
              og_site_name: site_title,
              og_image:
                OgImage.theme_url(canonical_url, theme_slug, %{
                  page: "article",
                  title: article.title,
                  description: description,
                  eyebrow: theme_eyebrow(theme_slug),
                  meta: formatted_date(article.published_at || article.inserted_at),
                  site: site_title,
                  cta: config["subscribe_cta"] || "Subscribe"
                })
            }

          nil ->
            not_found_meta(theme_slug, canonical_url, site_title, "article")
        end

      :tag ->
        tag = current_path |> String.split("/") |> List.last() |> to_string()
        title = "#{String.capitalize(tag)} · #{site_title}"
        description = "Articles tagged #{String.capitalize(tag)} on #{site_title}."

        %{
          page: :blog_index,
          page_title: title,
          page_description: description,
          og_site_name: site_title,
          og_image:
            OgImage.theme_url(canonical_url, theme_slug, %{
              page: "tag",
              title: String.capitalize(tag),
              description: description,
              eyebrow: theme_eyebrow(theme_slug),
              meta: "Category preview",
              site: site_title,
              cta: config["subscribe_cta"] || "Subscribe"
            })
        }
    end
  end

  @spec article_cache_signature([Article.t()]) :: String.t()
  defp article_cache_signature(articles) do
    articles
    |> Enum.map_join("|", fn article ->
      timestamp = article.updated_at || article.published_at || article.inserted_at
      "#{article.id}:#{format_signature_timestamp(timestamp)}"
    end)
  end

  @spec format_signature_timestamp(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp format_signature_timestamp(nil), do: "nil"
  defp format_signature_timestamp(%DateTime{} = datetime), do: DateTime.to_iso8601(datetime)

  defp format_signature_timestamp(%NaiveDateTime{} = datetime),
    do: NaiveDateTime.to_iso8601(datetime)

  @spec find_article(String.t(), [Article.t()]) :: Article.t() | nil
  defp find_article(current_path, articles) do
    slug = current_path |> String.split("/") |> List.last()
    Enum.find(articles, fn article -> article.slug == slug end)
  end

  @spec article_description(Article.t(), String.t()) :: String.t()
  defp article_description(article, site_description) do
    cond do
      is_binary(article.meta_description) and String.trim(article.meta_description) != "" ->
        article.meta_description

      is_binary(article.content_markdown) and String.trim(article.content_markdown) != "" ->
        article.content_markdown
        |> String.replace(~r/\s+/, " ")
        |> String.slice(0, 180)
        |> String.trim()

      true ->
        site_description
    end
  end

  @spec not_found_meta(String.t(), String.t(), String.t(), String.t()) :: map()
  defp not_found_meta(theme_slug, canonical_url, site_title, page) do
    description = "The requested preview #{page} was not found."

    %{
      page: :blog_index,
      page_title: "Preview not found · #{site_title}",
      page_description: description,
      og_site_name: site_title,
      og_image:
        OgImage.theme_url(canonical_url, theme_slug, %{
          page: page,
          title: "Preview not found",
          description: description,
          eyebrow: theme_eyebrow(theme_slug),
          meta: "Preview error",
          site: site_title
        })
    }
  end

  @spec theme_eyebrow(String.t()) :: String.t()
  defp theme_eyebrow("organic"), do: "Organic Theme"
  defp theme_eyebrow("highway"), do: "Highway Theme"
  defp theme_eyebrow("groovy"), do: "Groovy Theme"
  defp theme_eyebrow("brute"), do: "Brute Theme"
  defp theme_eyebrow("transact"), do: "Transact Theme"
  defp theme_eyebrow(theme_slug), do: raise("unsupported preview theme: #{inspect(theme_slug)}")

  @spec formatted_date(DateTime.t() | NaiveDateTime.t() | nil) :: String.t()
  defp formatted_date(nil), do: "Preview article"

  defp formatted_date(%DateTime{} = datetime) do
    "#{month_abbr(datetime.month)} #{datetime.day}, #{datetime.year}"
  end

  defp formatted_date(%NaiveDateTime{} = datetime) do
    "#{month_abbr(datetime.month)} #{datetime.day}, #{datetime.year}"
  end

  @spec month_abbr(1..12) :: String.t()
  defp month_abbr(1), do: "Jan"
  defp month_abbr(2), do: "Feb"
  defp month_abbr(3), do: "Mar"
  defp month_abbr(4), do: "Apr"
  defp month_abbr(5), do: "May"
  defp month_abbr(6), do: "Jun"
  defp month_abbr(7), do: "Jul"
  defp month_abbr(8), do: "Aug"
  defp month_abbr(9), do: "Sep"
  defp month_abbr(10), do: "Oct"
  defp month_abbr(11), do: "Nov"
  defp month_abbr(12), do: "Dec"
end
