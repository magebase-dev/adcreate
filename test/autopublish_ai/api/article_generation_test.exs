defmodule AutopublishAi.Api.ArticleGenerationTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Api.ArticleGeneration.OpenRouter
  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Workspace

  defmodule PrimaryFailureProvider do
    @behaviour AutopublishAi.Api.ArticleGeneration

    @impl true
    def generate(_workspace, _site, _article, job_type, _params, _model) do
      send(self(), {:primary_called, job_type})

      {:error,
       {:openrouter_http_error, 503,
        %{
          "error" => %{
            "code" => 503,
            "message" => "primary provider failed"
          }
        }}}
    end
  end

  defmodule BackupSpyProvider do
    @behaviour AutopublishAi.Api.ArticleGeneration

    @impl true
    def generate(_workspace, _site, _article, job_type, _params, model) do
      send(self(), {:backup_called, job_type, model})

      {:ok,
       %{
         provider: "gemini",
         provider_model: model,
         prompt_snapshot: %{"job_type" => job_type},
         output: %{"draft_markdown" => "# Backup draft"}
       }}
    end
  end

  setup do
    original_provider = Application.get_env(:autopublish_ai, :article_generation_provider)

    original_backup_provider =
      Application.get_env(:autopublish_ai, :article_generation_backup_provider)

    Application.put_env(
      :autopublish_ai,
      :article_generation_provider,
      PrimaryFailureProvider
    )

    Application.put_env(
      :autopublish_ai,
      :article_generation_backup_provider,
      BackupSpyProvider
    )

    on_exit(fn ->
      restore_env(:article_generation_provider, original_provider)
      restore_env(:article_generation_backup_provider, original_backup_provider)
    end)

    :ok
  end

  setup do
    :ok = Ecto.Adapters.SQL.Sandbox.checkout(AutopublishAi.Repo)
    :ok
  end

  test "rewrite_article returns the primary error without falling back" do
    assert {:error, {:openrouter_http_error, 503, _body}} =
             ArticleGeneration.generate(
               workspace(),
               site(),
               article(),
               "rewrite_article",
               %{},
               "openai/gpt-5.4"
             )

    assert_received {:primary_called, "rewrite_article"}
    refute_received {:backup_called, _, _}
  end

  test "rewrite_article prompt tells the model to keep the article at the target length" do
    stub_name = __MODULE__.RewritePromptStub
    original_api_key = System.get_env("OPENROUTER_API_KEY")
    original_req_defaults = Req.default_options()

    System.put_env("OPENROUTER_API_KEY", "test-openrouter-key")

    Req.Test.stub(stub_name, fn conn ->
      assert conn.method == "POST"
      assert conn.request_path == "/api/v1/chat/completions"

      [_, user_message] = conn.body_params["messages"]

      assert user_message["content"] =~
               "The rewritten draft_markdown must be a full-length article of about 2000 words."

      assert user_message["content"] =~
               "Do not return a summary, excerpt, or outline."

      Req.Test.json(conn, %{
        "choices" => [
          %{
            "message" => %{
              "content" =>
                Jason.encode!(%{
                  "draft_markdown" => "# Rewrite article",
                  "meta_title" => "Rewrite article",
                  "meta_description" => "Rewrite article description",
                  "seo_score" => 91,
                  "faq_schema_json" => %{"items" => []},
                  "article_schema_json" => %{"headline" => "Rewrite article"}
                })
            }
          }
        ]
      })
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    try do
      assert {:ok, %{provider: "openrouter", provider_model: "openai/gpt-5.4"}} =
               OpenRouter.generate(
                 workspace(),
                 site(),
                 article(),
                 "rewrite_article",
                 %{},
                 "openai/gpt-5.4"
               )
    after
      case original_api_key do
        nil -> System.delete_env("OPENROUTER_API_KEY")
        value -> System.put_env("OPENROUTER_API_KEY", value)
      end

      Req.default_options(original_req_defaults)
    end
  end

  test "generate_draft still falls back on fallbackable provider errors" do
    assert {:ok, %{provider: "gemini", provider_model: "gemini-3-flash-preview"}} =
             ArticleGeneration.generate(
               workspace(),
               site(),
               article(),
               "generate_draft",
               %{},
               "openai/gpt-5.4"
             )

    assert_received {:primary_called, "generate_draft"}
    assert_received {:backup_called, "generate_draft", "gemini-3-flash-preview"}
  end

  defp workspace do
    %Workspace{plan_key: "pro", settings: %{}}
  end

  defp site do
    %Site{id: Ecto.UUID.generate(), name: "Acme Site", primary_domain: "acme.example.com"}
  end

  defp article do
    %Article{
      title: "Ascension Guide",
      keywords: ["how to ascend"],
      target_word_count: 2000,
      language: "en",
      country: "US",
      locale: "en-US"
    }
  end

  defp restore_env(key, nil), do: Application.delete_env(:autopublish_ai, key)
  defp restore_env(key, value), do: Application.put_env(:autopublish_ai, key, value)
end
