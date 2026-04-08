defmodule AutopublishAiWeb.OgImagesController do
  @moduledoc "Cacheable server-rendered OG image cards at /og/:slug."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Cache
  alias AutopublishAiWeb.CacheHeaders

  @palettes [
    {"#0f172a", "#3b82f6", "#c4f82a"},
    {"#111827", "#8b5cf6", "#f59e0b"},
    {"#0b1020", "#06b6d4", "#a3e635"},
    {"#111111", "#60a5fa", "#f97316"}
  ]

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"slug" => slug} = params) do
    svg =
      Cache.fetch_layered(
        {:og_svg, slug, :erlang.phash2(params)},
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
      scope: "public:og:#{slug}",
      tags: ["og", "og:#{slug}"],
      version: Integer.to_string(:erlang.phash2({slug, params}))
    )
    |> send_resp(200, svg)
  end

  @spec render_svg(String.t(), map()) :: String.t()
  defp render_svg(slug, params) do
    title = required_text(params, "title")
    description = required_text(params, "description")
    site = required_text(params, "site")
    kind = required_text(params, "kind")
    page = required_text(params, "page")
    variant = required_text(params, "variant")
    eyebrow = optional_text(params, "eyebrow")
    meta = optional_text(params, "meta")
    cta = optional_text(params, "cta")
    {background, accent_a, accent_b} = palette_for_slug(slug, params)

    title_lines = wrap_text(title, 28, 2)
    description_lines = wrap_text(description, 58, 2)
    site_label = String.upcase(site)
    page_label = humanize_slug(page)
    variant_label = humanize_slug(variant)
    slug_label = humanize_slug(slug)
    eyebrow_label = eyebrow || kind_label(kind)
    meta_label = meta || variant_label

    """
    <svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" viewBox="0 0 1200 630" fill="none" role="img" aria-label="#{escape_svg(title)}">
      <defs>
        <linearGradient id="bg" x1="96" y1="42" x2="1140" y2="588" gradientUnits="userSpaceOnUse">
          <stop stop-color="#{background}"/>
          <stop offset="0.55" stop-color="#{accent_a}" stop-opacity="0.82"/>
          <stop offset="1" stop-color="#{accent_b}" stop-opacity="0.88"/>
        </linearGradient>
        <radialGradient id="glowA" cx="0" cy="0" r="1" gradientUnits="userSpaceOnUse" gradientTransform="translate(190 118) rotate(34) scale(220 220)">
          <stop stop-color="#{accent_b}" stop-opacity="0.38"/>
          <stop offset="1" stop-color="#{accent_b}" stop-opacity="0"/>
        </radialGradient>
        <radialGradient id="glowB" cx="0" cy="0" r="1" gradientUnits="userSpaceOnUse" gradientTransform="translate(1000 504) rotate(-34) scale(250 250)">
          <stop stop-color="#{accent_a}" stop-opacity="0.35"/>
          <stop offset="1" stop-color="#{accent_a}" stop-opacity="0"/>
        </radialGradient>
        <filter id="shadow" x="0" y="0" width="1200" height="630" filterUnits="userSpaceOnUse">
          <feDropShadow dx="0" dy="18" stdDeviation="20" flood-color="#000000" flood-opacity="0.28"/>
        </filter>
        <filter id="soft" x="0" y="0" width="1200" height="630" filterUnits="userSpaceOnUse">
          <feGaussianBlur stdDeviation="24"/>
        </filter>
      </defs>
      <rect width="1200" height="630" fill="url(#bg)"/>
      <circle cx="200" cy="110" r="180" fill="url(#glowA)" filter="url(#soft)"/>
      <circle cx="1020" cy="508" r="210" fill="url(#glowB)" filter="url(#soft)"/>
      <rect x="72" y="66" width="1056" height="498" rx="38" fill="white" fill-opacity="0.06" stroke="white" stroke-opacity="0.12" filter="url(#shadow)"/>
      <rect x="108" y="102" width="236" height="34" rx="17" fill="white" fill-opacity="0.14" stroke="white" stroke-opacity="0.18"/>
      <text x="130" y="124" fill="white" fill-opacity="0.9" font-family="Arial, Helvetica, sans-serif" font-size="18" font-weight="700" letter-spacing="0.12em">#{escape_svg(site_label)}</text>
      <text x="100" y="196" fill="white" fill-opacity="0.8" font-family="Arial, Helvetica, sans-serif" font-size="20" font-weight="700" letter-spacing="0.14em">#{escape_svg(String.upcase(eyebrow_label))}</text>
      <text x="100" y="268" fill="white" font-family="Arial, Helvetica, sans-serif" font-size="72" font-weight="800" letter-spacing="-0.04em">
        #{Enum.map_join(Enum.with_index(title_lines), "", fn {line, index} -> "<tspan x=\"100\" dy=\"#{if(index == 0, do: 0, else: 84)}\">#{escape_svg(line)}</tspan>" end)}
      </text>
      <text x="100" y="430" fill="white" fill-opacity="0.88" font-family="Arial, Helvetica, sans-serif" font-size="30" font-weight="500" letter-spacing="-0.02em">
        #{Enum.map_join(Enum.with_index(description_lines), "", fn {line, index} -> "<tspan x=\"100\" dy=\"#{if(index == 0, do: 0, else: 42)}\">#{escape_svg(line)}</tspan>" end)}
      </text>
      <rect x="830" y="108" width="268" height="354" rx="28" fill="white" fill-opacity="0.1" stroke="white" stroke-opacity="0.14"/>
      <text x="864" y="154" fill="white" fill-opacity="0.72" font-family="Arial, Helvetica, sans-serif" font-size="18" font-weight="700" letter-spacing="0.14em">CARD</text>
      <text x="864" y="214" fill="white" font-family="Arial, Helvetica, sans-serif" font-size="34" font-weight="800">#{escape_svg(page_label)}</text>
      <text x="864" y="258" fill="white" fill-opacity="0.84" font-family="Arial, Helvetica, sans-serif" font-size="20" font-weight="500">#{escape_svg(variant_label)}</text>
      <rect x="864" y="294" width="214" height="1" fill="white" fill-opacity="0.14"/>
      <text x="864" y="342" fill="white" fill-opacity="0.75" font-family="Arial, Helvetica, sans-serif" font-size="16" font-weight="700" letter-spacing="0.12em">META</text>
      <text x="864" y="376" fill="white" font-family="Arial, Helvetica, sans-serif" font-size="24" font-weight="700">#{escape_svg(meta_label)}</text>
      <text x="864" y="426" fill="white" fill-opacity="0.76" font-family="Arial, Helvetica, sans-serif" font-size="18" font-weight="600">#{escape_svg(cta || "Auto-published")}</text>
      <text x="100" y="540" fill="white" fill-opacity="0.74" font-family="Arial, Helvetica, sans-serif" font-size="20" font-weight="700" letter-spacing="0.08em">#{escape_svg(slug_label)} • #{escape_svg(site_label)}</text>
    </svg>
    """
    |> String.trim()
  end

  @spec palette_for_slug(String.t(), map()) :: {String.t(), String.t(), String.t()}
  defp palette_for_slug(slug, params) do
    seed = optional_text(params, "seed") || ""

    Enum.at(@palettes, :erlang.phash2({slug, seed}, length(@palettes)))
  end

  @spec kind_label(String.t()) :: String.t()
  defp kind_label(kind) do
    kind
    |> String.replace("_", " ")
    |> String.replace("-", " ")
    |> String.upcase()
  end

  @spec humanize_slug(String.t()) :: String.t()
  defp humanize_slug(value) do
    value
    |> String.replace("-", " ")
    |> String.replace("_", " ")
    |> String.split(~r/\s+/, trim: true)
    |> Enum.map_join(" ", &String.capitalize/1)
  end

  @spec wrap_text(String.t(), pos_integer(), pos_integer()) :: [String.t()]
  defp wrap_text(text, max_chars, max_lines) do
    words = String.split(text, ~r/\s+/, trim: true)
    wrap_text(words, max_chars, max_lines, [], [])
  end

  defp wrap_text([], _max_chars, _max_lines, current, lines) do
    finalize_lines(current, lines)
  end

  defp wrap_text(_words, _max_chars, max_lines, current, lines) when length(lines) >= max_lines do
    finalize_lines(current, lines)
  end

  defp wrap_text([word | rest], max_chars, max_lines, current, lines) do
    candidate = Enum.join(current ++ [word], " ")

    cond do
      current == [] ->
        wrap_text(rest, max_chars, max_lines, [word], lines)

      String.length(candidate) <= max_chars ->
        wrap_text(rest, max_chars, max_lines, current ++ [word], lines)

      true ->
        wrap_text(rest, max_chars, max_lines, [word], [Enum.join(current, " ") | lines])
    end
  end

  defp finalize_lines([], lines), do: Enum.reverse(lines)
  defp finalize_lines(current, lines), do: Enum.reverse([Enum.join(current, " ") | lines])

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

  @spec required_text(map(), String.t()) :: String.t()
  defp required_text(params, key) do
    case optional_text(params, key) do
      nil -> raise("missing required OG image param: #{key}")
      value -> value
    end
  end

  @spec escape_svg(String.t()) :: String.t()
  defp escape_svg(value) do
    value
    |> Phoenix.HTML.html_escape()
    |> Phoenix.HTML.safe_to_string()
  end
end
