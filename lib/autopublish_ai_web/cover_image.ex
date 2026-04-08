defmodule AutopublishAiWeb.CoverImage do
  @moduledoc "Cover image URL helpers for article thumbnails and editor previews."

  @render_path "/cover"

  @spec article_card_url(String.t(), map()) :: String.t()
  def article_card_url(slug, params) do
    slug = String.trim(slug)

    if slug == "" do
      raise "cover image slug is required"
    end

    params =
      %{
        "kind" => Map.get(params, :kind, "cover"),
        "page" => Map.get(params, :page, "article"),
        "variant" => Map.get(params, :variant, "card"),
        "slug" => slug
      }
      |> put_optional_text(params, :title)
      |> put_optional_text(params, :description)
      |> put_optional_text(params, :site)
      |> put_optional_text(params, :meta)
      |> put_optional_text(params, :cta)
      |> put_optional_text(params, :seed)
      |> put_optional_text(params, :site_id)

    @render_path <> "/" <> slug <> "?" <> URI.encode_query(params)
  end

  @spec put_optional_text(map(), map(), atom()) :: map()
  defp put_optional_text(acc, params, key) do
    case Map.get(params, key) do
      value when is_binary(value) ->
        trimmed = String.trim(value)

        if trimmed == "" do
          acc
        else
          Map.put(acc, Atom.to_string(key), trimmed)
        end

      value when is_integer(value) ->
        Map.put(acc, Atom.to_string(key), Integer.to_string(value))

      nil ->
        acc

      value ->
        Map.put(acc, Atom.to_string(key), to_string(value))
    end
  end
end
