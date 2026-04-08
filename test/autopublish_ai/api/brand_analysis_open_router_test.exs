defmodule AutopublishAi.Api.BrandAnalysis.OpenRouterTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.BrandAnalysis.OpenRouter
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.Workspace

  defmodule RawPayloadStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error,
       %{
         response_body: %{
           "summary" => nil,
           "brand_voice" => :authoritative,
           "top_keywords" => [
             %{"keyword" => :managed_blogs, "count" => "3"},
             %{keyword: 42, count: "2"},
             %{"keyword" => 1.5, "count" => -1},
             %{"keyword" => "", "count" => "oops"},
             "  editorial systems  "
           ]
         }
       }}
    end
  end

  defmodule AtomPayloadStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error,
       %{
         response_body: %{
           summary: :brand_direction,
           brand_voice: :pragmatic,
           top_keywords: [%{keyword: :ignored, count: 1}]
         }
       }}
    end
  end

  defmodule InvalidBodyStub do
    def generate_text(_model_spec, _messages, _opts), do: {:error, %{response_body: "{"}}
  end

  defmodule ChoicesPayloadStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error,
       %{
         response_body: %{
           "choices" => [
             %{
               "message" => %{
                 "content" =>
                   Jason.encode!(%{
                     "summary" => 1.5,
                     "brand_voice" => "authoritative",
                     "top_keywords" => [
                       %{"keyword" => :managed_blogs, "count" => "3"},
                       %{keyword: 42, count: "2"}
                     ]
                   })
               }
             }
           ]
         }
       }}
    end
  end

  defmodule UnexpectedMapStub do
    def generate_text(_model_spec, _messages, _opts),
      do: {:error, %{response_body: %{"unexpected" => true}}}
  end

  setup do
    original_api_key = System.get_env("OPENROUTER_API_KEY")
    original_req_defaults = Req.default_options()
    original_req_llm_module = Application.get_env(:autopublish_ai, :req_llm_module)

    System.put_env("OPENROUTER_API_KEY", "test-openrouter-key")

    on_exit(fn ->
      restore_env("OPENROUTER_API_KEY", original_api_key)
      Req.default_options(original_req_defaults)
      restore_req_llm_module(original_req_llm_module)
    end)

    :ok
  end

  test "analyze normalizes the OpenRouter response payload" do
    stub_name = __MODULE__.BrandAnalysisStub

    Req.Test.stub(stub_name, fn conn ->
      assert conn.method == "POST"
      assert conn.request_path == "/api/v1/chat/completions"

      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "content" =>
                Jason.encode!(%{
                  "summary" => "  Brand direction for managed blogs.  ",
                  "brand_voice" => :authoritative,
                  "top_keywords" => [
                    %{"keyword" => "managed blogs", "count" => "3"},
                    %{keyword: "content operations", count: 2},
                    "  editorial systems  ",
                    ""
                  ]
                })
            }
          }
        ]
      })
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    site = %Site{
      name: "Example",
      primary_domain: "example.com",
      brand_voice: "Practical",
      brand_overview: "Editorial automation",
      key_features: ["auto-publish"]
    }

    document = %SiteBrandDocument{
      source_url: "https://example.com",
      page_title: "Example Home",
      content_markdown: "# Example\n\nBrand analysis source content."
    }

    workspace = %Workspace{plan_key: "scale", settings: %{}}

    assert {:ok, result} =
             OpenRouter.analyze(
               site,
               document,
               [%{title: "Intro to workflows", keywords: ["content ops"]}],
               workspace
             )

    assert result["summary"] == "Brand direction for managed blogs."
    assert result["brand_voice"] == "authoritative"

    assert result["top_keywords"] == [
             %{"keyword" => "managed blogs", "count" => 3},
             %{"keyword" => "content operations", "count" => 2},
             %{"keyword" => "editorial systems", "count" => 1}
           ]
  end

  test "analyze fails loudly when the api key is missing" do
    System.delete_env("OPENROUTER_API_KEY")

    assert {:error, :missing_openrouter_api_key} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})
  end

  test "analyze returns an http error when OpenRouter rejects the request" do
    stub_name = __MODULE__.BrandAnalysisHttpErrorStub

    Req.Test.stub(stub_name, fn conn ->
      conn
      |> Plug.Conn.put_status(502)
      |> Req.Test.json(%{"error" => "bad_gateway"})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, {:brand_analysis_http_error, 502, %{"error" => "bad_gateway"}}} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})
  end

  test "analyze returns an explicit error for malformed completion payloads" do
    stub_name = __MODULE__.BrandAnalysisMalformedStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.json(conn, %{"unexpected" => true})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, :unexpected_brand_analysis_response} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})
  end

  test "analyze handles binary response bodies and invalid keyword payloads" do
    stub_name = __MODULE__.BrandAnalysisBinaryStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.text(
        conn,
        Jason.encode!(%{
          "choices" => [
            %{
              "message" => %{
                "content" =>
                  Jason.encode!(%{
                    "summary" => "   ",
                    "brand_voice" => "",
                    "top_keywords" => "invalid"
                  })
              }
            }
          ]
        })
      )
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})

    assert result["summary"] == ""
    assert result["brand_voice"] == ""
    assert result["top_keywords"] == []
  end

  test "analyze returns a decode error for invalid outer JSON bodies" do
    stub_name = __MODULE__.BrandAnalysisOuterJsonStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.text(conn, "{")
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, %Jason.DecodeError{}} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})
  end

  test "analyze normalizes raw map payloads and keyword variants" do
    Application.put_env(:autopublish_ai, :req_llm_module, RawPayloadStub)

    site = %Site{
      name: "Example",
      primary_domain: "example.com",
      brand_voice: "Practical",
      brand_overview: "Editorial automation",
      key_features: ["auto-publish"]
    }

    document = %SiteBrandDocument{
      source_url: "https://example.com",
      page_title: "Example Home",
      content_markdown: "# Example\n\nBrand analysis source content."
    }

    workspace = %Workspace{plan_key: "scale", settings: %{}}

    assert {:ok, result} =
             OpenRouter.analyze(
               site,
               document,
               [%{title: "Intro to workflows", keywords: ["content ops"]}],
               workspace
             )

    assert result["summary"] == "nil"
    assert result["brand_voice"] == :authoritative

    assert result["top_keywords"] == [
             %{"keyword" => "managed_blogs", "count" => 3},
             %{"keyword" => "42", "count" => 2},
             %{"keyword" => "1.50000000000000000000e+00", "count" => 0},
             %{"keyword" => "editorial systems", "count" => 1}
           ]
  end

  test "analyze handles atom-key payloads, choices envelopes, and invalid bodies" do
    Application.put_env(:autopublish_ai, :req_llm_module, AtomPayloadStub)

    assert {:ok, atom_result} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})

    assert atom_result["summary"] == ""
    assert atom_result["top_keywords"] == []

    Application.put_env(:autopublish_ai, :req_llm_module, ChoicesPayloadStub)

    assert {:ok, choices_result} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})

    assert choices_result["summary"] == :erlang.float_to_binary(1.5)

    assert choices_result["top_keywords"] == [
             %{"keyword" => "managed_blogs", "count" => 3},
             %{"keyword" => "42", "count" => 2}
           ]

    Application.put_env(:autopublish_ai, :req_llm_module, UnexpectedMapStub)

    assert {:error, :unexpected_brand_analysis_response} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})

    Application.put_env(:autopublish_ai, :req_llm_module, InvalidBodyStub)

    assert {:error, %Jason.DecodeError{}} =
             OpenRouter.analyze(%Site{}, %SiteBrandDocument{}, [], %Workspace{plan_key: "scale"})
  end

  @spec restore_env(String.t(), String.t() | nil) :: :ok
  defp restore_env(name, nil) do
    System.delete_env(name)
    :ok
  end

  defp restore_env(name, value) do
    System.put_env(name, value)
    :ok
  end

  @spec restore_req_llm_module(module() | nil) :: :ok
  defp restore_req_llm_module(nil) do
    Application.delete_env(:autopublish_ai, :req_llm_module)
    :ok
  end

  defp restore_req_llm_module(module) do
    Application.put_env(:autopublish_ai, :req_llm_module, module)
    :ok
  end
end
