defmodule AutopublishAi.Api.BrandKeywordResearch.OpenRouterTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.BrandKeywordResearch.OpenRouter
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument

  setup do
    original_api_key = System.get_env("OPENROUTER_API_KEY")
    original_req_defaults = Req.default_options()

    System.put_env("OPENROUTER_API_KEY", "test-openrouter-key")

    on_exit(fn ->
      case original_api_key do
        nil -> System.delete_env("OPENROUTER_API_KEY")
        value -> System.put_env("OPENROUTER_API_KEY", value)
      end

      Req.default_options(original_req_defaults)
    end)

    :ok
  end

  test "returns a structured HTTP error when OpenRouter responds with 402" do
    stub_name = __MODULE__.OpenRouter402Stub

    Req.Test.stub(stub_name, fn conn ->
      conn
      |> Plug.Conn.put_status(402)
      |> Req.Test.json(%{"error" => %{"message" => "insufficient credits"}})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    site = %Site{name: "Acme Media", primary_domain: "acme.example.com"}

    document = %SiteBrandDocument{
      source_url: "https://acme.example.com",
      content_markdown: "# Acme Media landing page"
    }

    assert {:error, {:brand_keyword_http_error, 402, body}} =
             OpenRouter.suggest(site, document, 1, "en-US", [])

    assert body["error"]["message"] == "insufficient credits"
  end
end
