defmodule AutopublishAi.Api.VisibilityScan.OpenRouterTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.SiteBrandDocument
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.VisibilityScan.OpenRouter

  defmodule PayloadStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error,
       %{
         response_body: %{
           "latest_score" => "84.2",
           "share_of_voice" => "0.37",
           "recommendations" => ["Expand FAQ coverage", " ", 123],
           "platform_breakdown" => [
             %{"platform" => "chatgpt", "citations" => "2"},
             %{platform: :perplexity, citations: -1},
             %{"platform" => 1.5, "citations" => "not-a-number"},
             %{}
           ],
           "citations" => [
             %{
               "platform" => "chatgpt",
               "query" => "managed blog platform",
               "rank" => "1",
               "mentioned_domain" => "example.com",
               "cited_url" => "https://example.com/blog/overview",
               "competitor_domain" => "",
               "sentiment" => "positive",
               "action_hint" => "Expand supporting content"
             },
             %{
               platform: :gemini,
               query: 404,
               rank: -2,
               mentioned_domain: :example_com,
               cited_url: 12.5,
               competitor_domain: :none,
               sentiment: :neutral,
               action_hint: 11
             }
           ],
           "scan_runs" => [
             %{
               "model" => "openai/gpt-5.4-mini",
               "label" => "ChatGPT 5.4 mini",
               "platform" => "chatgpt",
               "search_enabled" => true,
               "search_mode" => "tools",
               "latest_score" => "91",
               "share_of_voice" => "0.50",
               "recommendations" => [" A ", "", :b],
               "platform_breakdown" => [%{platform: :chatgpt, citations: "1"}, %{}],
               "citations" => [
                 %{
                   platform: :chatgpt,
                   query: 1,
                   rank: "2",
                   mentioned_domain: :ex,
                   cited_url: 1.5,
                   competitor_domain: nil,
                   sentiment: :positive,
                   action_hint: 11
                 }
               ]
             },
             %{
               model: "perplexity/sonar-pro-search",
               label: nil,
               platform: :perplexity,
               search_enabled: false,
               search_mode: :web_search_options,
               latest_score: nil,
               share_of_voice: "oops",
               recommendations: nil,
               platform_breakdown: "bad",
               citations: "bad"
             }
           ],
           "scan_mode" => nil,
           "scan_query" => "   "
         }
       }}
    end
  end

  defmodule JsonDecodeErrorStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error, struct!(ReqLLM.Error.API.JSONDecode, raw_response: "{bad", position: 7)}
    end
  end

  defmodule RequestErrorStub do
    def generate_text(_model_spec, _messages, _opts) do
      {:error,
       struct!(ReqLLM.Error.API.Request, status: 429, response_body: %{"error" => "rate_limited"})}
    end
  end

  defmodule StatusMapErrorStub do
    def generate_text(_model_spec, _messages, _opts),
      do: {:error, %{status: 500, body: %{"error" => "oops"}}}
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

  test "analyze normalizes response data for visibility scans" do
    stub_name = __MODULE__.VisibilityScanStub

    Req.Test.stub(stub_name, fn conn ->
      assert conn.method == "POST"
      assert conn.request_path == "/api/v1/chat/completions"

      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "content" =>
                Jason.encode!(%{
                  "latest_score" => "84.2",
                  "share_of_voice" => 0.37,
                  "recommendations" => ["Expand FAQ coverage", " ", 123],
                  "platform_breakdown" => [
                    %{"platform" => "chatgpt", "citations" => "2"},
                    %{platform: :gemini, citations: 1}
                  ],
                  "citations" => [
                    %{
                      "platform" => "chatgpt",
                      "query" => "managed blog platform",
                      "rank" => "1",
                      "mentioned_domain" => "example.com",
                      "cited_url" => "https://example.com/blog/overview",
                      "competitor_domain" => "",
                      "sentiment" => "positive",
                      "action_hint" => "Expand supporting content"
                    }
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
      content_markdown: "# Example\n\nVisibility source content."
    }

    project = %VisibilityProject{
      brand_domain: "example.com",
      locale: "en-US",
      keywords: ["managed blogs"],
      competitor_domains: ["competitor.com"]
    }

    workspace = %Workspace{plan_key: "scale", settings: %{}}

    assert {:ok, result} =
             OpenRouter.analyze(
               site,
               document,
               [%{title: "Visibility article", keywords: ["seo"]}],
               project,
               %{"query" => "managed blog platform"},
               workspace
             )

    assert result["latest_score"] == 84.2
    assert result["share_of_voice"] == 0.37
    assert result["recommendations"] == ["Expand FAQ coverage", "123"]

    assert result["platform_breakdown"] == [
             %{"platform" => "chatgpt", "citations" => 2},
             %{"platform" => "gemini", "citations" => 1}
           ]

    assert result["citations"] == [
             %{
               "platform" => "chatgpt",
               "query" => "managed blog platform",
               "rank" => 1,
               "mentioned_domain" => "example.com",
               "cited_url" => "https://example.com/blog/overview",
               "competitor_domain" => "",
               "sentiment" => "positive",
               "action_hint" => "Expand supporting content"
             }
           ]
  end

  test "source_kind marks the provider as verified" do
    assert OpenRouter.source_kind() == :verified
  end

  test "analyze fails loudly when the api key is missing" do
    System.delete_env("OPENROUTER_API_KEY")

    assert {:error, :missing_openrouter_api_key} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze returns an http error for rejected completion requests" do
    stub_name = __MODULE__.VisibilityScanHttpErrorStub

    Req.Test.stub(stub_name, fn conn ->
      conn
      |> Plug.Conn.put_status(429)
      |> Req.Test.json(%{"error" => "rate_limited"})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, {:visibility_scan_http_error, 429, %{"error" => "rate_limited"}}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze returns an explicit error for malformed completion payloads" do
    stub_name = __MODULE__.VisibilityScanMalformedStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.json(conn, %{"choices" => [%{"message" => %{"content" => "not-json"}}]})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, %Jason.DecodeError{}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze handles binary response bodies and invalid collection fields" do
    stub_name = __MODULE__.VisibilityScanBinaryStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.text(
        conn,
        Jason.encode!(%{
          "choices" => [
            %{
              "message" => %{
                "content" =>
                  Jason.encode!(%{
                    "latest_score" => 91,
                    "share_of_voice" => "0.42",
                    "recommendations" => nil,
                    "platform_breakdown" => "invalid",
                    "citations" => "invalid"
                  })
              }
            }
          ]
        })
      )
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )

    assert result["latest_score"] == 91.0
    assert result["share_of_voice"] == 0.42
    assert result["recommendations"] == []
    assert result["platform_breakdown"] == []
    assert result["citations"] == []
  end

  test "analyze returns an explicit error for unexpected response envelopes" do
    stub_name = __MODULE__.VisibilityScanUnexpectedStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.json(conn, %{"unexpected" => true})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, :unexpected_visibility_scan_response} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze normalizes atom-key citation fields and invalid score values" do
    stub_name = __MODULE__.VisibilityScanAtomKeyStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "content" =>
                Jason.encode!(%{
                  "latest_score" => "not-a-number",
                  "share_of_voice" => "oops",
                  "recommendations" => [:expand_entities],
                  "platform_breakdown" => [
                    %{platform: :chatgpt, citations: -1},
                    %{}
                  ],
                  "citations" => [
                    %{
                      platform: :chatgpt,
                      query: 404,
                      rank: -2,
                      mentioned_domain: :example_com,
                      cited_url: 12.5,
                      competitor_domain: :none,
                      sentiment: :neutral,
                      action_hint: 11
                    }
                  ]
                })
            }
          }
        ]
      })
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )

    assert result["latest_score"] == 0.0
    assert result["share_of_voice"] == 0.0
    assert result["recommendations"] == ["expand_entities"]
    assert result["platform_breakdown"] == [%{"platform" => "chatgpt", "citations" => 0}]

    assert result["citations"] == [
             %{
               "platform" => "chatgpt",
               "query" => "404",
               "rank" => 0,
               "mentioned_domain" => "example_com",
               "cited_url" => :erlang.float_to_binary(12.5),
               "competitor_domain" => "none",
               "sentiment" => "neutral",
               "action_hint" => "11"
             }
           ]
  end

  test "analyze returns a decode error for invalid outer JSON bodies" do
    stub_name = __MODULE__.VisibilityScanOuterJsonStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.text(conn, "{")
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, %Jason.DecodeError{}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze normalizes payloads with mixed field types and scan runs" do
    Application.put_env(:autopublish_ai, :req_llm_module, PayloadStub)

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
      content_markdown: "# Example\n\nVisibility source content."
    }

    project = %VisibilityProject{
      brand_domain: "example.com",
      locale: "en-US",
      keywords: ["managed blogs"],
      competitor_domains: ["competitor.com"]
    }

    workspace = %Workspace{plan_key: "scale", settings: %{}}

    assert {:ok, result} =
             OpenRouter.analyze(
               site,
               document,
               [%{title: "Visibility article", keywords: ["seo"]}],
               project,
               %{"query" => "  AI model API  "},
               workspace
             )

    assert result["latest_score"] == 84.2
    assert result["share_of_voice"] == 0.37
    assert result["recommendations"] == ["Expand FAQ coverage", "123"]
    assert result["scan_mode"] == "combined_runs"
    assert result["scan_query"] == "AI model API"
    assert length(result["scan_runs"]) == 6

    assert result["platform_breakdown"] == [
             %{"platform" => "chatgpt", "citations" => 2},
             %{"platform" => "perplexity", "citations" => 0},
             %{"platform" => "1.50000000000000000000e+00", "citations" => 0}
           ]

    assert length(result["citations"]) == 2
  end

  test "analyze normalizes provider errors from the req llm seam" do
    Application.put_env(:autopublish_ai, :req_llm_module, JsonDecodeErrorStub)

    assert {:error, %Jason.DecodeError{}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )

    Application.put_env(:autopublish_ai, :req_llm_module, RequestErrorStub)

    assert {:error, {:visibility_scan_http_error, 429, %{"error" => "rate_limited"}}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )

    Application.put_env(:autopublish_ai, :req_llm_module, StatusMapErrorStub)

    assert {:error, {:visibility_scan_http_error, 500, %{"error" => "oops"}}} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )
  end

  test "analyze normalizes nil, boolean, and list fields from decoded JSON payloads" do
    stub_name = __MODULE__.VisibilityScanMixedJsonStub

    Req.Test.stub(stub_name, fn conn ->
      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "content" =>
                Jason.encode!(%{
                  "latest_score" => nil,
                  "share_of_voice" => 1,
                  "recommendations" => [],
                  "platform_breakdown" => [
                    %{"platform" => true, "citations" => "invalid"}
                  ],
                  "citations" => [
                    %{
                      "platform" => true,
                      "query" => [65, 66],
                      "rank" => "invalid",
                      "mentioned_domain" => nil,
                      "cited_url" => [67, 68],
                      "competitor_domain" => nil,
                      "sentiment" => true,
                      "action_hint" => nil
                    }
                  ]
                })
            }
          }
        ]
      })
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             OpenRouter.analyze(
               %Site{},
               %SiteBrandDocument{},
               [],
               %VisibilityProject{},
               %{},
               %Workspace{plan_key: "scale"}
             )

    assert result["latest_score"] == 0.0
    assert result["share_of_voice"] == 1.0
    assert result["platform_breakdown"] == [%{"platform" => "true", "citations" => 0}]

    assert result["citations"] == [
             %{
               "platform" => "true",
               "query" => "AB",
               "rank" => 0,
               "mentioned_domain" => "nil",
               "cited_url" => "CD",
               "competitor_domain" => "nil",
               "sentiment" => "true",
               "action_hint" => "nil"
             }
           ]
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
