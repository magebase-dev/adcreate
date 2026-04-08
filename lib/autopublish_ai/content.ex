defmodule AutopublishAi.Content do
  @moduledoc "Ash domain for core workspace, site, article, and publishing entities."

  use Ash.Domain,
    extensions: [AshTypescript.Rpc, AshAdmin.Domain, AshPaperTrail.Domain, AshAi, AshPhoenix]

  admin do
    show? true
  end

  paper_trail do
    include_versions? true
  end

  tools do
    tool :read_articles, AutopublishAi.Content.Resources.Article, :read
    tool :create_article, AutopublishAi.Content.Resources.Article, :create
    tool :update_article, AutopublishAi.Content.Resources.Article, :update
    tool :read_sites, AutopublishAi.Content.Resources.Site, :read
    tool :read_workspaces, AutopublishAi.Content.Resources.Workspace, :read
  end

  execution do
    timeout :timer.seconds(30)
  end

  typescript_rpc do
    resource AutopublishAi.Content.Resources.Workspace do
      rpc_action(:list_workspaces, :read)
      rpc_action(:create_workspace, :create)
      rpc_action(:update_workspace, :update)
    end

    resource AutopublishAi.Content.Resources.Site do
      rpc_action(:list_sites, :read)
      rpc_action(:create_site, :create)
      rpc_action(:update_site, :update)
    end

    resource AutopublishAi.Content.Resources.Article do
      rpc_action(:list_articles, :read)
      rpc_action(:create_article, :create)
      rpc_action(:update_article, :update)
    end

    resource AutopublishAi.Content.Resources.PublishJob do
      rpc_action(:list_publish_jobs, :read)
      rpc_action(:create_publish_job, :create)
      rpc_action(:update_publish_job, :update)
    end

    resource AutopublishAi.Content.Resources.ThemeHosting do
      rpc_action(:list_theme_hostings, :read)
      rpc_action(:create_theme_hosting, :create)
      rpc_action(:update_theme_hosting, :update)
    end
  end

  resources do
    resource AutopublishAi.Content.Resources.Workspace
    resource AutopublishAi.Content.Resources.Site
    resource AutopublishAi.Content.Resources.Article
    resource AutopublishAi.Content.Resources.PublishJob
    resource AutopublishAi.Content.Resources.ThemeHosting
    resource AutopublishAi.Content.Resources.CustomDomain
    resource AutopublishAi.Content.Resources.StorageBlob
    resource AutopublishAi.Content.Resources.StorageAttachment
  end
end
