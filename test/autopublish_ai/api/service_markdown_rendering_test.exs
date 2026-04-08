defmodule AutopublishAi.Api.ServiceMarkdownRenderingTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.Models.Article
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Repo

  defmodule MarkdownProviderStub do
    @behaviour AutopublishAi.Api.ArticleGeneration

    @impl true
    def generate(_workspace, _site, _article, job_type, _params, model) do
      send(self(), {:provider_called, job_type, model})

      case job_type do
        "generate_draft" ->
          {:ok,
           %{
             provider: "openrouter",
             provider_model: model,
             prompt_snapshot: %{"job_type" => job_type},
             output: %{
               "draft_markdown" =>
                 "# Hard Skills\n\n**Hard Skills:** are the technical, teachable abilities that help a software engineer ship products. *Rust* and **Elixir** both show how language choice can shape architecture.\n\n1. ***Specific***: Capture the exact workflow.\n2. ***Specific***: Keep the checklist ordered.",
               "meta_title" => "Hard Skills",
               "meta_description" => "Hard skills rendered from markdown.",
               "seo_score" => 91,
               "faq_schema_json" => %{"items" => []},
               "article_schema_json" => %{"headline" => "Hard Skills"}
             }
           }}

        "seo_pass" ->
          {:ok,
           %{
             provider: "openrouter",
             provider_model: model,
             prompt_snapshot: %{"job_type" => job_type},
             output: %{
               "seo_score" => 95,
               "meta_title" => "Optimized Title",
               "meta_description" => "Optimized description",
               "faq_schema_json" => %{"items" => []},
               "article_schema_json" => %{"headline" => "Optimized Title"}
             }
           }}

        _ ->
          {:ok,
           %{
             provider: "openrouter",
             provider_model: model,
             prompt_snapshot: %{"job_type" => job_type},
             output: %{"status" => "ok"}
           }}
      end
    end
  end

  setup do
    :ok = Ecto.Adapters.SQL.Sandbox.checkout(Repo)

    original_provider = Application.get_env(:autopublish_ai, :article_generation_provider)

    original_backup_provider =
      Application.get_env(:autopublish_ai, :article_generation_backup_provider)

    Application.put_env(:autopublish_ai, :article_generation_provider, MarkdownProviderStub)

    Application.put_env(
      :autopublish_ai,
      :article_generation_backup_provider,
      MarkdownProviderStub
    )

    suffix = Integer.to_string(System.unique_integer([:positive]))

    user =
      %User{}
      |> User.create_changeset(%{
        email: "markdown-test-user-#{suffix}@example.com",
        name: "Markdown Test User #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Markdown Test Workspace #{suffix}",
        slug: "markdown-test-workspace-#{suffix}",
        tenant: "markdown-test-workspace-#{suffix}",
        owner_user_id: user.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Markdown Test Site #{suffix}",
        slug: "markdown-test-site-#{suffix}",
        primary_domain: "markdown-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    on_exit(fn ->
      restore_env(:article_generation_provider, original_provider)
      restore_env(:article_generation_backup_provider, original_backup_provider)
    end)

    {:ok, %{workspace: workspace, site: site}}
  end

  test "generate_draft renders bold, italic, and ordered markdown into html", %{
    workspace: workspace,
    site: site
  } do
    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: "Hard Skills",
        slug: "hard-skills",
        language: "en",
        country: "US",
        locale: "en-US",
        status: "draft",
        source_type: "keyword",
        content_markdown: "Initial draft body for hard skills content."
      })
      |> Repo.insert!()

    assert {:ok, %{article: updated_article}} =
             Service.run_article_generation(
               %{workspace_id: workspace.id},
               article.id,
               "generate_draft",
               %{}
             )

    assert updated_article.content_html =~ "<strong>Hard Skills:</strong>"
    assert updated_article.content_html =~ "<em>Rust</em>"
    assert updated_article.content_html =~ "<strong>Elixir</strong>"
    assert updated_article.content_html =~ "<ol>"

    assert updated_article.content_html =~
             "<strong><em>Specific</em></strong>: Capture the exact workflow."

    refute updated_article.content_html =~ "**Hard Skills:**"
    refute updated_article.content_html =~ "1. ***Specific***"
    refute updated_article.content_html =~ "*Rust*"
  end

  test "seo_pass requires more than 100 markdown words", %{workspace: workspace, site: site} do
    article =
      %Article{}
      |> Article.create_changeset(%{
        site_id: site.id,
        tenant: workspace.tenant,
        title: "Short Article",
        slug: "short-article",
        language: "en",
        country: "US",
        locale: "en-US",
        status: "draft",
        source_type: "keyword",
        content_markdown: "Too short to optimize.",
        content_html: "<p>Too short to optimize.</p>"
      })
      |> Repo.insert!()

    assert {:error, :seo_pass_requires_more_than_100_words} =
             Service.run_article_generation(
               %{workspace_id: workspace.id},
               article.id,
               "seo_pass",
               %{}
             )

    refute_received {:provider_called, "seo_pass", _}
  end

  defp restore_env(key, nil), do: Application.delete_env(:autopublish_ai, key)
  defp restore_env(key, value), do: Application.put_env(:autopublish_ai, key, value)
end
