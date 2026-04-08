defmodule AutopublishAiWeb.Dashboard.ArticleLocalization do
  @moduledoc false

  @countries [
    %{code: "US", label: "United States", emoji_flag: "🇺🇸"},
    %{code: "GB", label: "United Kingdom", emoji_flag: "🇬🇧"},
    %{code: "CA", label: "Canada", emoji_flag: "🇨🇦"},
    %{code: "AU", label: "Australia", emoji_flag: "🇦🇺"},
    %{code: "FR", label: "France", emoji_flag: "🇫🇷"},
    %{code: "DE", label: "Germany", emoji_flag: "🇩🇪"},
    %{code: "ES", label: "Spain", emoji_flag: "🇪🇸"}
  ]

  @locales [
    %{code: "en-US", label: "English (United States)", country_code: "US", emoji_flag: "🇺🇸"},
    %{code: "en-GB", label: "English (United Kingdom)", country_code: "GB", emoji_flag: "🇬🇧"},
    %{code: "en-CA", label: "English (Canada)", country_code: "CA", emoji_flag: "🇨🇦"},
    %{code: "en-AU", label: "English (Australia)", country_code: "AU", emoji_flag: "🇦🇺"},
    %{code: "fr-FR", label: "French (France)", country_code: "FR", emoji_flag: "🇫🇷"},
    %{code: "de-DE", label: "German (Germany)", country_code: "DE", emoji_flag: "🇩🇪"},
    %{code: "es-ES", label: "Spanish (Spain)", country_code: "ES", emoji_flag: "🇪🇸"}
  ]

  @default_country "US"
  @default_locale "en-US"

  @spec countries() :: [map()]
  def countries, do: @countries

  @spec locales() :: [map()]
  def locales, do: @locales

  @spec country_codes() :: [String.t()]
  def country_codes, do: Enum.map(@countries, & &1.code)

  @spec locale_codes() :: [String.t()]
  def locale_codes, do: Enum.map(@locales, & &1.code)

  @spec default_country() :: String.t()
  def default_country, do: @default_country

  @spec default_locale() :: String.t()
  def default_locale, do: @default_locale

  @spec flag_class(String.t()) :: String.t()
  def flag_class(code) when is_binary(code), do: "flag:#{code}"

  @spec country_label(String.t()) :: String.t()
  def country_label(code) when is_binary(code) do
    case Enum.find(@countries, fn option -> option.code == code end) do
      %{label: label} -> label
      nil -> raise "unknown article country #{inspect(code)}"
    end
  end

  @spec locale_label(String.t()) :: String.t()
  def locale_label(code) when is_binary(code) do
    case Enum.find(@locales, fn option -> option.code == code end) do
      %{label: label} -> label
      nil -> raise "unknown article locale #{inspect(code)}"
    end
  end

  @spec country_for_locale(String.t()) :: String.t()
  def country_for_locale(locale) when is_binary(locale) do
    case Enum.find(@locales, fn option -> option.code == locale end) do
      %{country_code: country_code} -> country_code
      nil -> raise "unknown article locale #{inspect(locale)}"
    end
  end

  @spec language_for_locale(String.t()) :: String.t()
  def language_for_locale(locale) when is_binary(locale) do
    case String.split(locale, "-", parts: 2) do
      [language, _country] when language != "" -> language
      [language] when language != "" -> language
      _ -> raise "invalid article locale #{inspect(locale)}"
    end
  end
end
