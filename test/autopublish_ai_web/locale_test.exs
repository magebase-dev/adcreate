defmodule AutopublishAiWeb.LocaleTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.Locale

  describe "resolve/3" do
    test "prefers an explicit locale param and normalizes region tags" do
      assert Locale.resolve("es-ES", nil, []) == "es"
    end

    test "falls back to the session locale when no param is present" do
      assert Locale.resolve(nil, "es-MX", []) == "es"
    end

    test "falls back to the Accept-Language header when no param or session locale exists" do
      assert Locale.resolve(nil, nil, ["es-ES,es;q=0.9,en;q=0.8"]) == "es"
    end

    test "returns the default locale for unsupported values" do
      assert Locale.resolve("pt-BR", nil, []) == "en"
      assert Locale.resolve(nil, nil, ["pt-BR,pt;q=0.9"]) == "en"
    end
  end

  describe "localize_path/2" do
    test "adds a locale query for non-default locales" do
      assert Locale.localize_path("/dashboard/sites", "es") == "/dashboard/sites?locale=es"
    end

    test "does not add a locale query for the default locale" do
      assert Locale.localize_path("/dashboard/sites", "en") == "/dashboard/sites"
    end

    test "replaces an existing locale query" do
      assert Locale.localize_path("/dashboard/sites?locale=en&site_id=abc", "es") ==
               "/dashboard/sites?locale=es&site_id=abc"
    end
  end
end
