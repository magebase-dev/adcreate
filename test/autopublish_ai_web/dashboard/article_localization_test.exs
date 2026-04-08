defmodule AutopublishAiWeb.Dashboard.ArticleLocalizationTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.Dashboard.ArticleLocalization

  test "exposes the documented countries, locales, and defaults" do
    assert ArticleLocalization.countries() == [
             %{code: "US", label: "United States", emoji_flag: "🇺🇸"},
             %{code: "GB", label: "United Kingdom", emoji_flag: "🇬🇧"},
             %{code: "CA", label: "Canada", emoji_flag: "🇨🇦"},
             %{code: "AU", label: "Australia", emoji_flag: "🇦🇺"},
             %{code: "FR", label: "France", emoji_flag: "🇫🇷"},
             %{code: "DE", label: "Germany", emoji_flag: "🇩🇪"},
             %{code: "ES", label: "Spain", emoji_flag: "🇪🇸"}
           ]

    assert ArticleLocalization.locales() == [
             %{
               code: "en-US",
               label: "English (United States)",
               country_code: "US",
               emoji_flag: "🇺🇸"
             },
             %{
               code: "en-GB",
               label: "English (United Kingdom)",
               country_code: "GB",
               emoji_flag: "🇬🇧"
             },
             %{code: "en-CA", label: "English (Canada)", country_code: "CA", emoji_flag: "🇨🇦"},
             %{code: "en-AU", label: "English (Australia)", country_code: "AU", emoji_flag: "🇦🇺"},
             %{code: "fr-FR", label: "French (France)", country_code: "FR", emoji_flag: "🇫🇷"},
             %{code: "de-DE", label: "German (Germany)", country_code: "DE", emoji_flag: "🇩🇪"},
             %{code: "es-ES", label: "Spanish (Spain)", country_code: "ES", emoji_flag: "🇪🇸"}
           ]

    assert ArticleLocalization.country_codes() == ["US", "GB", "CA", "AU", "FR", "DE", "ES"]

    assert ArticleLocalization.locale_codes() == [
             "en-US",
             "en-GB",
             "en-CA",
             "en-AU",
             "fr-FR",
             "de-DE",
             "es-ES"
           ]

    assert ArticleLocalization.default_country() == "US"
    assert ArticleLocalization.default_locale() == "en-US"
    assert ArticleLocalization.flag_class("CA") == "flag:CA"
    assert ArticleLocalization.country_label("DE") == "Germany"
    assert ArticleLocalization.locale_label("en-AU") == "English (Australia)"
    assert ArticleLocalization.country_for_locale("fr-FR") == "FR"
    assert ArticleLocalization.language_for_locale("es-ES") == "es"
  end

  test "raises loudly for unknown localization codes" do
    assert_raise RuntimeError, "unknown article country \"ZZ\"", fn ->
      ArticleLocalization.country_label("ZZ")
    end

    assert_raise RuntimeError, "unknown article locale \"zz-ZZ\"", fn ->
      ArticleLocalization.locale_label("zz-ZZ")
    end

    assert_raise RuntimeError, "unknown article locale \"zz-ZZ\"", fn ->
      ArticleLocalization.country_for_locale("zz-ZZ")
    end

    assert_raise RuntimeError, "invalid article locale \"\"", fn ->
      ArticleLocalization.language_for_locale("")
    end
  end
end
