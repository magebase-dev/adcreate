defmodule AutopublishAiWeb.SEO do
  @moduledoc "Central server-rendered SEO metadata for controllers and LiveViews."

  alias AutopublishAi.Cache

  @site_name "AutoPublish AI"
  @default_description "AutoPublish AI helps you research, draft, optimize, publish, and monitor AI-assisted content."
  @default_language "en"
  @default_og_image_path "/images/hero-illustration.svg"
  @twitter_card "summary_large_image"
  @organization_same_as [
    "https://twitter.com/autopublishai",
    "https://linkedin.com/company/autopublishai"
  ]

  @public_routes [
    "/",
    "/pricing",
    "/product-tour",
    "/ai-writer",
    "/auto-blogging",
    "/youtube-to-blog-post",
    "/ai-search-visibility",
    "/google-search-console",
    "/wordpress",
    "/shopify-ai-app",
    "/micro-tools",
    "/blog",
    "/chatgpt-vs-autopublishai",
    "/privacy-policy",
    "/term-of-use"
  ]

  @meta_keys ~w(
    title
    page_title
    description
    page_description
    canonical_url
    current_url
    og_image
    og_site_name
    site_name
    robots
    lang
    page
    page_type
    published_at
    updated_at
  )a

  @spec public_routes() :: [String.t()]
  def public_routes, do: @public_routes

  @spec site_name() :: String.t()
  def site_name, do: @site_name

  @spec default_description() :: String.t()
  def default_description, do: @default_description

  @spec build_meta(map(), map()) :: map()
  def build_meta(assigns, overrides \\ %{}) do
    metadata =
      assigns
      |> normalize_meta_map()
      |> Map.merge(normalize_meta_map(overrides))

    Cache.fetch_local(:public, {:seo_meta, metadata}, :timer.minutes(10), fn ->
      do_build_meta(metadata)
    end)
  end

  @spec do_build_meta(map()) :: map()
  defp do_build_meta(metadata) do
    base_url = base_url(metadata)
    title = text_value(metadata, :page_title, text_value(metadata, :title, @site_name))

    description =
      text_value(
        metadata,
        :page_description,
        text_value(metadata, :description, @default_description)
      )

    site_name = text_value(metadata, :site_name, text_value(metadata, :og_site_name, @site_name))
    lang = text_value(metadata, :lang, @default_language)
    page_type = page_type(metadata)
    canonical_url = canonical_url(metadata, base_url)
    og_image = og_image_url(metadata, base_url, canonical_url)
    robots = optional_text_value(metadata, :robots)

    %{
      title: title,
      description: description,
      canonical_url: canonical_url,
      lang: lang,
      robots: robots,
      site_name: site_name,
      site_url: base_url,
      page_type: page_type,
      og_image: og_image,
      og: %{
        title: title,
        description: description,
        type: og_type(page_type),
        url: canonical_url,
        image: og_image,
        site_name: site_name
      },
      twitter: %{
        card: @twitter_card,
        title: title,
        description: description,
        image: og_image
      },
      json_ld:
        build_json_ld(%{
          title: title,
          description: description,
          canonical_url: canonical_url,
          og_image: og_image,
          lang: lang,
          page_type: page_type,
          site_name: site_name,
          site_url: base_url,
          published_at: optional_datetime_value(metadata, :published_at),
          updated_at: optional_datetime_value(metadata, :updated_at)
        })
    }
  end

  @spec build_json_ld(map()) :: [map()]
  def build_json_ld(meta) when is_map(meta) do
    webpage_schema = web_page_schema(meta)
    organization_schema = organization_schema(meta)

    case Map.get(meta, :page_type) do
      :article -> [webpage_schema, article_schema(meta), organization_schema]
      _ -> [webpage_schema, organization_schema]
    end
  end

  @spec page_type(map()) :: :article | :web_page
  defp page_type(metadata) do
    case optional_text_value(metadata, :page_type) || fetch_value(metadata, :page) do
      "article" -> :article
      "web_page" -> :web_page
      page when page in [:blog_post, :article] -> :article
      _ -> :web_page
    end
  end

  @spec og_type(:article | :web_page) :: String.t()
  defp og_type(:article), do: "article"
  defp og_type(:web_page), do: "website"

  @spec web_page_schema(map()) :: map()
  defp web_page_schema(meta) do
    %{
      "@context" => "https://schema.org",
      "@type" => "WebPage",
      "name" => Map.fetch!(meta, :title),
      "description" => Map.fetch!(meta, :description),
      "url" => Map.fetch!(meta, :canonical_url),
      "inLanguage" => Map.fetch!(meta, :lang),
      "primaryImageOfPage" => %{
        "@type" => "ImageObject",
        "url" => Map.fetch!(meta, :og_image)
      },
      "isPartOf" => %{
        "@type" => "WebSite",
        "name" => Map.fetch!(meta, :site_name),
        "url" => Map.fetch!(meta, :site_url)
      }
    }
  end

  @spec article_schema(map()) :: map()
  defp article_schema(meta) do
    schema = %{
      "@context" => "https://schema.org",
      "@type" => "Article",
      "headline" => Map.fetch!(meta, :title),
      "description" => Map.fetch!(meta, :description),
      "mainEntityOfPage" => Map.fetch!(meta, :canonical_url),
      "url" => Map.fetch!(meta, :canonical_url),
      "author" => organization_reference(meta),
      "publisher" => organization_reference(meta),
      "image" => [Map.fetch!(meta, :og_image)]
    }

    schema
    |> maybe_put_datetime("datePublished", Map.get(meta, :published_at))
    |> maybe_put_datetime("dateModified", Map.get(meta, :updated_at))
  end

  @spec organization_schema(map()) :: map()
  defp organization_schema(meta) do
    %{
      "@context" => "https://schema.org",
      "@type" => "Organization",
      "name" => Map.fetch!(meta, :site_name),
      "url" => Map.fetch!(meta, :site_url),
      "sameAs" => @organization_same_as
    }
  end

  @spec organization_reference(map()) :: map()
  defp organization_reference(meta) do
    %{
      "@type" => "Organization",
      "name" => Map.fetch!(meta, :site_name),
      "url" => Map.fetch!(meta, :site_url)
    }
  end

  @spec canonical_url(map(), String.t()) :: String.t()
  defp canonical_url(metadata, base_url) do
    value =
      case optional_text_value(metadata, :canonical_url) do
        nil -> optional_text_value(metadata, :current_url) || base_url
        absolute_or_relative_url -> absolute_or_relative_url
      end

    base_url
    |> normalize_absolute_url(value)
    |> strip_query_and_fragment()
  end

  @spec og_image_url(map(), String.t(), String.t()) :: String.t()
  defp og_image_url(metadata, base_url, canonical_url) do
    metadata
    |> optional_text_value(:og_image)
    |> case do
      nil -> normalize_absolute_url(base_url, default_og_image_path(canonical_url))
      value -> normalize_absolute_url(base_url, value)
    end
  end

  @spec default_og_image_path(String.t()) :: String.t()
  defp default_og_image_path(_canonical_url), do: @default_og_image_path

  @spec base_url(map()) :: String.t()
  defp base_url(metadata) do
    metadata
    |> optional_text_value(:current_url)
    |> case do
      nil -> optional_text_value(metadata, :canonical_url) || AutopublishAiWeb.Endpoint.url()
      value -> value
    end
    |> URI.parse()
    |> normalize_base_url()
  end

  @spec normalize_base_url(URI.t()) :: String.t()
  defp normalize_base_url(%URI{scheme: scheme, host: host, port: port})
       when is_binary(scheme) and is_binary(host) do
    suffix =
      case port do
        nil -> ""
        80 -> ""
        443 -> ""
        value -> ":#{value}"
      end

    scheme <> "://" <> host <> suffix
  end

  defp normalize_base_url(_uri), do: AutopublishAiWeb.Endpoint.url()

  @spec normalize_absolute_url(String.t(), String.t()) :: String.t()
  defp normalize_absolute_url(base_url, value) when is_binary(value) do
    case URI.parse(value) do
      %URI{scheme: scheme, host: host} when is_binary(scheme) and is_binary(host) ->
        value

      %URI{path: path} when is_binary(path) and path != "" ->
        base_url
        |> URI.parse()
        |> URI.merge(value)
        |> URI.to_string()

      _ ->
        base_url
    end
  end

  defp normalize_absolute_url(base_url, _value), do: base_url

  @spec strip_query_and_fragment(String.t()) :: String.t()
  defp strip_query_and_fragment(value) do
    value
    |> URI.parse()
    |> Map.put(:query, nil)
    |> Map.put(:fragment, nil)
    |> URI.to_string()
  end

  @spec normalize_meta_map(map()) :: map()
  defp normalize_meta_map(map) when is_map(map) do
    Enum.reduce(@meta_keys, %{}, fn key, acc ->
      case fetch_value(map, key) do
        nil -> acc
        value -> Map.put(acc, key, value)
      end
    end)
  end

  @spec fetch_value(map(), atom()) :: term() | nil
  defp fetch_value(map, key) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end

  @spec text_value(map(), atom(), String.t() | nil) :: String.t() | nil
  defp text_value(map, key, default) do
    case optional_text_value(map, key) do
      nil -> default
      value -> value
    end
  end

  @spec optional_text_value(map(), atom()) :: String.t() | nil
  defp optional_text_value(map, key) do
    case fetch_value(map, key) do
      value when is_nil(value) ->
        nil

      value when is_binary(value) ->
        value
        |> String.trim()
        |> case do
          "" -> nil
          trimmed -> trimmed
        end

      value when is_atom(value) ->
        value |> Atom.to_string() |> String.trim()

      value ->
        value
        |> to_string()
        |> String.trim()
        |> case do
          "" -> nil
          trimmed -> trimmed
        end
    end
  end

  @spec optional_datetime_value(map(), atom()) :: DateTime.t() | nil
  defp optional_datetime_value(map, key) do
    case fetch_value(map, key) do
      %DateTime{} = datetime ->
        datetime

      %NaiveDateTime{} = naive ->
        DateTime.from_naive!(NaiveDateTime.truncate(naive, :second), "Etc/UTC")

      _ ->
        nil
    end
  end

  @spec maybe_put_datetime(map(), String.t(), DateTime.t() | nil) :: map()
  defp maybe_put_datetime(schema, _key, nil), do: schema

  defp maybe_put_datetime(schema, key, %DateTime{} = datetime) do
    Map.put(schema, key, DateTime.to_iso8601(datetime))
  end
end
