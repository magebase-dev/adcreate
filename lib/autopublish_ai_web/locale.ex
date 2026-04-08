defmodule AutopublishAiWeb.Locale do
  @moduledoc "Shared locale resolution and localized path helpers for controllers and LiveViews."

  alias AutopublishAiWeb.Gettext, as: WebGettext

  @default_locale "en"
  @locale_options [
    %{code: "en", label: "English"},
    %{code: "es", label: "Español"}
  ]
  @supported_locales Map.new(@locale_options, &{&1.code, &1})

  @spec default_locale() :: String.t()
  def default_locale, do: @default_locale

  @spec locale_options() :: [map()]
  def locale_options, do: @locale_options

  @spec current_locale() :: String.t()
  def current_locale do
    Gettext.get_locale(WebGettext)
    |> normalize_locale()
    |> case do
      nil -> @default_locale
      locale -> locale
    end
  end

  @spec put_locale(String.t() | nil) :: String.t()
  def put_locale(locale) do
    locale = normalize_locale(locale) || @default_locale
    Gettext.put_locale(WebGettext, locale)
    locale
  end

  @spec resolve(String.t() | nil, String.t() | nil, [String.t()]) :: String.t()
  def resolve(param_locale, session_locale, accept_language_headers) do
    normalize_locale(param_locale) ||
      normalize_locale(session_locale) ||
      accept_language_locale(accept_language_headers) ||
      @default_locale
  end

  @spec localize_path(String.t(), String.t() | nil) :: String.t()
  def localize_path(path, locale \\ current_locale()) when is_binary(path) do
    normalized_locale = normalize_locale(locale) || @default_locale
    uri = URI.parse(path)

    query_items =
      uri.query
      |> decode_query_items()
      |> Enum.reject(fn {key, _value} -> key == "locale" end)
      |> maybe_prepend_locale(normalized_locale)

    uri
    |> Map.put(:query, encode_query_items(query_items))
    |> URI.to_string()
  end

  @spec normalize_locale(String.t() | nil) :: String.t() | nil
  def normalize_locale(locale) when is_binary(locale) do
    locale =
      locale
      |> String.trim()
      |> String.replace("_", "-")
      |> String.downcase()

    cond do
      locale == "" ->
        nil

      Map.has_key?(@supported_locales, locale) ->
        locale

      true ->
        locale
        |> String.split("-", parts: 2)
        |> List.first()
        |> case do
          language when is_binary(language) ->
            if Map.has_key?(@supported_locales, language), do: language, else: nil

          _other ->
            nil
        end
    end
  end

  def normalize_locale(_locale), do: nil

  @spec accept_language_locale([String.t()]) :: String.t() | nil
  defp accept_language_locale(headers) when is_list(headers) do
    headers
    |> Enum.flat_map(&String.split(&1, ","))
    |> Enum.map(&String.trim/1)
    |> Enum.map(fn entry ->
      entry
      |> String.split(";", parts: 2)
      |> List.first()
    end)
    |> Enum.find_value(&normalize_locale/1)
  end

  defp accept_language_locale(_headers), do: nil

  @spec decode_query_items(String.t() | nil) :: [{String.t(), String.t()}]
  defp decode_query_items(nil), do: []
  defp decode_query_items(query), do: Enum.to_list(URI.query_decoder(query))

  @spec maybe_prepend_locale([{String.t(), String.t()}], String.t()) :: [{String.t(), String.t()}]
  defp maybe_prepend_locale(query_items, @default_locale), do: query_items
  defp maybe_prepend_locale(query_items, locale), do: [{"locale", locale} | query_items]

  @spec encode_query_items([{String.t(), String.t()}]) :: String.t() | nil
  defp encode_query_items([]), do: nil
  defp encode_query_items(query_items), do: URI.encode_query(query_items)
end
