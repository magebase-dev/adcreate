defmodule AutopublishAiWeb.CoverImagesController do
  @moduledoc "Cacheable server-rendered cover image cards at /cover/:slug."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Cache
  alias AutopublishAiWeb.CacheHeaders

  @palettes [
    {"#0b1020", "#0ea5e9", "#a3e635"},
    {"#111111", "#8b5cf6", "#f59e0b"},
    {"#10241d", "#14b8a6", "#c4f82a"},
    {"#1f1234", "#fb7185", "#60a5fa"},
    {"#172033", "#38bdf8", "#f97316"},
    {"#171717", "#22c55e", "#fbbf24"}
  ]

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"slug" => slug} = params) do
    svg =
      Cache.fetch_layered(
        {:cover_svg, slug, :erlang.phash2(params)},
        :timer.minutes(15),
        :timer.hours(24),
        fn -> render_svg(slug, params) end
      )

    conn
    |> put_resp_content_type("image/svg+xml")
    |> CacheHeaders.put_public_headers(
      browser_ttl_ms: :timer.hours(1),
      edge_ttl_ms: :timer.hours(24),
      stale_ttl_ms: :timer.hours(24 * 7),
      scope: "public:cover:#{slug}",
      tags: ["cover", "cover:#{slug}"],
      version: Integer.to_string(:erlang.phash2({slug, params}))
    )
    |> send_resp(200, svg)
  end

  @spec render_svg(String.t(), map()) :: String.t()
  defp render_svg(slug, params) do
    variant = optional_text(params, "variant") || "card"
    {background, accent_a, accent_b} = palette_for_slug(slug, params)

    {width, height, panel_x, panel_y, panel_width, panel_height} =
      case variant do
        "hero" -> {1200, 800, 72, 64, 1056, 672}
        _ -> {1200, 800, 72, 64, 1056, 672}
      end

    """
    <svg xmlns="http://www.w3.org/2000/svg" width="#{width}" height="#{height}" viewBox="0 0 #{width} #{height}" fill="none" role="img" aria-label="Article cover image">
      <defs>
        <linearGradient id="bg" x1="96" y1="42" x2="#{width - 60}" y2="#{height - 42}" gradientUnits="userSpaceOnUse">
          <stop stop-color="#{background}"/>
          <stop offset="0.52" stop-color="#{accent_a}" stop-opacity="0.78"/>
          <stop offset="1" stop-color="#{accent_b}" stop-opacity="0.9"/>
        </linearGradient>
        <radialGradient id="glowA" cx="0" cy="0" r="1" gradientUnits="userSpaceOnUse" gradientTransform="translate(180 132) rotate(36) scale(220 220)">
          <stop stop-color="#{accent_b}" stop-opacity="0.4"/>
          <stop offset="1" stop-color="#{accent_b}" stop-opacity="0"/>
        </radialGradient>
        <radialGradient id="glowB" cx="0" cy="0" r="1" gradientUnits="userSpaceOnUse" gradientTransform="translate(#{width - 160} #{height - 150}) rotate(-32) scale(220 220)">
          <stop stop-color="#{accent_a}" stop-opacity="0.35"/>
          <stop offset="1" stop-color="#{accent_a}" stop-opacity="0"/>
        </radialGradient>
        <filter id="shadow" x="0" y="0" width="#{width}" height="#{height}" filterUnits="userSpaceOnUse">
          <feDropShadow dx="0" dy="18" stdDeviation="20" flood-color="#000000" flood-opacity="0.28"/>
        </filter>
        <filter id="soft" x="0" y="0" width="#{width}" height="#{height}" filterUnits="userSpaceOnUse">
          <feGaussianBlur stdDeviation="24"/>
        </filter>
        <pattern id="mesh" width="48" height="48" patternUnits="userSpaceOnUse">
          <circle cx="1.2" cy="1.2" r="1.2" fill="#FFFFFF" fill-opacity="0.08"/>
        </pattern>
      </defs>
      <rect width="#{width}" height="#{height}" fill="url(#bg)"/>
      <rect width="#{width}" height="#{height}" fill="url(#mesh)" opacity="0.35"/>
      <circle cx="190" cy="110" r="180" fill="url(#glowA)" filter="url(#soft)"/>
      <circle cx="#{width - 160}" cy="#{height - 150}" r="220" fill="url(#glowB)" filter="url(#soft)"/>

      <rect x="#{panel_x}" y="#{panel_y}" width="#{panel_width}" height="#{panel_height}" rx="38" fill="#FFFFFF" fill-opacity="0.06" stroke="#FFFFFF" stroke-opacity="0.12" filter="url(#shadow)"/>

      <rect x="108" y="104" width="246" height="36" rx="18" fill="#FFFFFF" fill-opacity="0.14" stroke="#FFFFFF" stroke-opacity="0.18"/>
      <rect x="118" y="118" width="60" height="8" rx="4" fill="#FFFFFF" fill-opacity="0.9"/>

      <rect x="864" y="108" width="226" height="312" rx="28" fill="#FFFFFF" fill-opacity="0.1" stroke="#FFFFFF" stroke-opacity="0.14"/>
      <rect x="900" y="142" width="150" height="18" rx="9" fill="#FFFFFF" fill-opacity="0.24"/>
      <rect x="900" y="190" width="92" height="52" rx="20" fill="#FFFFFF" fill-opacity="0.16"/>
      <rect x="900" y="258" width="140" height="14" rx="7" fill="#FFFFFF" fill-opacity="0.18"/>
      <rect x="900" y="286" width="108" height="14" rx="7" fill="#FFFFFF" fill-opacity="0.18"/>
      <rect x="900" y="314" width="122" height="14" rx="7" fill="#FFFFFF" fill-opacity="0.18"/>

      <rect x="152" y="470" width="246" height="140" rx="30" fill="#FFFFFF" fill-opacity="0.09" stroke="#FFFFFF" stroke-opacity="0.12"/>
      <rect x="194" y="512" width="162" height="20" rx="10" fill="#{accent_b}" fill-opacity="0.72"/>
      <rect x="194" y="544" width="128" height="20" rx="10" fill="#{accent_a}" fill-opacity="0.62"/>

      <rect x="466" y="444" width="296" height="186" rx="34" fill="#FFFFFF" fill-opacity="0.08" stroke="#FFFFFF" stroke-opacity="0.12"/>
      <circle cx="534" cy="516" r="40" fill="#{accent_a}" fill-opacity="0.46"/>
      <circle cx="654" cy="548" r="52" fill="#{accent_b}" fill-opacity="0.42"/>
      <rect x="510" y="566" width="168" height="16" rx="8" fill="#FFFFFF" fill-opacity="0.18"/>
    </svg>
    """
    |> String.trim()
  end

  @spec palette_for_slug(String.t(), map()) :: {String.t(), String.t(), String.t()}
  defp palette_for_slug(slug, params) do
    seed = optional_text(params, "seed") || ""

    Enum.at(@palettes, :erlang.phash2({slug, seed}, length(@palettes)))
  end

  @spec optional_text(map(), String.t()) :: String.t() | nil
  defp optional_text(params, key) do
    case Map.get(params, key) do
      value when is_binary(value) ->
        value
        |> String.trim()
        |> case do
          "" -> nil
          trimmed -> trimmed
        end

      _ ->
        nil
    end
  end
end
