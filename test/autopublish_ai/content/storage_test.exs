defmodule AutopublishAi.Content.StorageTest do
  use AutopublishAi.DataCase, async: false

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Article, as: ArticleRecord
  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Content.Resources.Article

  setup do
    AshStorage.Service.Test.reset!()
    :ok
  end

  test "article featured_image stores and loads an attached blob" do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    owner =
      %User{}
      |> User.create_changeset(%{
        email: "storage-owner-#{suffix}@example.com",
        name: "Storage Owner #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Storage Workspace #{suffix}",
        slug: "storage-workspace-#{suffix}",
        tenant: "storage-workspace-#{suffix}",
        owner_user_id: owner.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    site =
      %Site{}
      |> Site.create_changeset(%{
        workspace_id: workspace.id,
        tenant: workspace.tenant,
        name: "Storage Site #{suffix}",
        slug: "storage-site-#{suffix}",
        primary_domain: "storage-#{suffix}.example.com",
        cms_type: "managed",
        default_language: "en",
        region: "us",
        status: "active"
      })
      |> Repo.insert!()

    article_record =
      %ArticleRecord{}
      |> ArticleRecord.create_changeset(%{
        site_id: site.id,
        tenant: site.tenant,
        title: "Storage Article #{suffix}",
        slug: "storage-article-#{suffix}",
        language: "en",
        status: "draft",
        source_type: "keyword"
      })
      |> Repo.insert!()

    article =
      Ash.get!(
        Article,
        article_record.id,
        domain: AutopublishAi.Content,
        tenant: site.tenant
      )

    assert {:ok, %{blob: blob}} =
             AshStorage.Operations.attach(
               article,
               :featured_image,
               "image-bytes",
               filename: "featured.jpg",
               content_type: "image/jpeg"
             )

    assert blob.filename == "featured.jpg"

    loaded_article =
      article
      |> Ash.load!([:featured_image_url, featured_image: :blob], tenant: site.tenant)

    assert loaded_article.featured_image.blob.filename == "featured.jpg"
    assert is_binary(loaded_article.featured_image_url)
  end
end
