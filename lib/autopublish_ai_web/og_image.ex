defmodule AutopublishAiWeb.OgImage do
  @moduledoc false

  @site_name "AutoPublish AI"
  @render_path "/og"
  @public_marketing_pages ~w(
    landing
    blogs_hosting
    pricing
    product_tour
    themes
    ai_writer
    auto_blogging
    youtube_to_blog_post
    ai_search_visibility
    google_search_console
    wordpress
    shopify_ai_app
    micro_tools
    micro_tool_detail
    blog_index
    comparison_chatgpt
    privacy_policy
    term_of_use
    onboarding
  )
  @public_marketing_page_atoms Enum.map(@public_marketing_pages, &String.to_atom/1)

  @spec public_url(map()) :: String.t()
  def public_url(assigns) do
    page = Map.fetch!(assigns, :page)
    title = Map.fetch!(assigns, :title)
    description = Map.fetch!(assigns, :page_description)
    hero = Map.get(assigns, :hero, %{})

    params = %{
      "kind" => public_kind(page),
      "page" => to_string(page),
      "variant" => public_variant(page, Map.get(assigns, :template)),
      "slug" => public_slug(page),
      "title" => title,
      "description" => description,
      "eyebrow" => Map.get(hero, "eyebrow", ""),
      "meta" => public_meta(assigns),
      "site" => @site_name,
      "cta" => public_cta(assigns)
    }

    build_url(Map.fetch!(assigns, :canonical_url), params)
  end

  @spec theme_url(String.t(), String.t(), map()) :: String.t()
  def theme_url(canonical_url, theme_slug, params) do
    build_url(canonical_url, %{
      "kind" => "theme",
      "theme" => theme_slug,
      "slug" => theme_slug,
      "page" => Map.fetch!(params, :page),
      "variant" => "theme",
      "title" => Map.fetch!(params, :title),
      "description" => Map.fetch!(params, :description),
      "eyebrow" => Map.get(params, :eyebrow, ""),
      "meta" => Map.get(params, :meta, ""),
      "site" => Map.fetch!(params, :site),
      "cta" => Map.get(params, :cta, "")
    })
  end

  @spec article_card_url(String.t(), map()) :: String.t()
  def article_card_url(slug, params) do
    query =
      %{
        "kind" => Map.get(params, :kind, "article"),
        "page" => Map.get(params, :page, "article"),
        "variant" => Map.get(params, :variant, "card"),
        "slug" => slug,
        "title" => Map.fetch!(params, :title),
        "description" => Map.fetch!(params, :description),
        "site" => Map.fetch!(params, :site),
        "meta" => Map.get(params, :meta, ""),
        "cta" => Map.get(params, :cta, ""),
        "seed" => Map.get(params, :seed, ""),
        "site_id" => Map.get(params, :site_id, "")
      }
      |> Enum.reject(fn {_key, value} -> value in [nil, ""] end)
      |> Enum.into(%{})
      |> URI.encode_query()

    @render_path <> "/" <> slug <> "?" <> query
  end

  @spec site_name() :: String.t()
  def site_name, do: @site_name

  @spec build_url(String.t(), map()) :: String.t()
  defp build_url(canonical_url, params) do
    base =
      canonical_url
      |> URI.parse()
      |> base_url()

    slug = Map.fetch!(params, "slug")

    query =
      params
      |> Enum.reject(fn {_key, value} -> value in [nil, ""] end)
      |> Enum.into(%{})
      |> URI.encode_query()

    base <> @render_path <> "/" <> slug <> "?" <> query
  end

  @spec base_url(URI.t()) :: String.t()
  defp base_url(%URI{scheme: scheme, host: host, port: port})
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

  defp base_url(_uri), do: raise("canonical_url is required to build OG image URLs")

  @spec public_kind(atom()) :: String.t()
  defp public_kind(:blog_post), do: "blog"
  defp public_kind(page) when page in @public_marketing_page_atoms, do: "marketing"
  defp public_kind(page), do: raise("unsupported public OG page: #{inspect(page)}")

  @spec public_slug(atom()) :: String.t()
  defp public_slug(:blog_post), do: "blog-post"
  defp public_slug(:blog_index), do: "blog"
  defp public_slug(:micro_tools), do: "micro-tools"
  defp public_slug(:micro_tool_detail), do: "micro-tool"
  defp public_slug(:comparison_chatgpt), do: "chatgpt-vs-autopublishai"

  defp public_slug(page) when page in @public_marketing_page_atoms do
    page
    |> Atom.to_string()
    |> String.replace("_", "-")
  end

  defp public_slug(page), do: raise("unsupported public OG page: #{inspect(page)}")

  @spec public_variant(atom(), String.t() | nil) :: String.t()
  defp public_variant(:blog_post, _template), do: "blog-post"
  defp public_variant(:landing, _template), do: "landing"
  defp public_variant(:pricing, _template), do: "product"
  defp public_variant(:micro_tools, _template), do: "grid"
  defp public_variant(:micro_tool_detail, _template), do: "grid"
  defp public_variant(:blog_index, _template), do: "grid"
  defp public_variant(:comparison_chatgpt, _template), do: "comparison"
  defp public_variant(page, _template) when page in [:privacy_policy, :term_of_use], do: "paper"

  defp public_variant(_page, template)
       when template in ["dashboard", "stack", "workflow", "paper"],
       do: "docs"

  defp public_variant(_page, template) when template in ["grid"], do: "grid"

  defp public_variant(page, template),
    do: raise("unsupported public OG variant for #{inspect(page)} / #{inspect(template)}")

  @spec public_meta(map()) :: String.t()
  defp public_meta(%{page: :landing, hero_note: hero_note}) when is_binary(hero_note),
    do: hero_note

  defp public_meta(%{page: :blog_post}), do: "AutoPublish AI Blog"
  defp public_meta(%{page: :micro_tool_detail}), do: "Micro Tool"

  defp public_meta(%{template: template}) when is_binary(template),
    do: String.capitalize(template)

  defp public_meta(_assigns), do: @site_name

  @spec public_cta(map()) :: String.t()
  defp public_cta(%{hero_primary: %{"label" => label}}) when is_binary(label), do: label
  defp public_cta(_assigns), do: ""
end
