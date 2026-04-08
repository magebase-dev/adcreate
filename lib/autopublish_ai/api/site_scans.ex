defmodule AutopublishAi.Api.SiteScans do
  @moduledoc false

  import Ecto.Query

  alias AutopublishAi.Api.BrandAnalysis
  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.VisibilityProject
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Repo

  @spec refresh_site!(String.t(), String.t()) :: map()
  def refresh_site!(workspace_id, site_id) do
    brand_analysis = BrandAnalysis.refresh_site!(workspace_id, site_id)
    {:ok, _visibility_scan} = refresh_visibility!(workspace_id, site_id)

    %{brand_analysis: brand_analysis}
  end

  @spec refresh_visibility!(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def refresh_visibility!(workspace_id, site_id) do
    site = Repo.get_by!(Site, id: site_id, workspace_id: workspace_id)
    project = visibility_project_for_site!(workspace_id, site)

    Service.run_visibility_scan(%{workspace_id: workspace_id}, project.id, %{})
  end

  @spec refresh_all_sites!() :: non_neg_integer()
  def refresh_all_sites! do
    Repo.all(
      from(site in Site,
        where: site.onboarding_status == "completed",
        order_by: [asc: site.workspace_id, asc: site.id]
      )
    )
    |> Enum.reduce(0, fn site, count ->
      refresh_site!(site.workspace_id, site.id)
      count + 1
    end)
  end

  @spec visibility_project_for_site!(String.t(), Site.t()) :: VisibilityProject.t()
  defp visibility_project_for_site!(workspace_id, %Site{} = site) do
    case Repo.one(
           from(project in VisibilityProject,
             join: site_row in Site,
             on: site_row.id == project.site_id,
             where: project.site_id == ^site.id and site_row.workspace_id == ^workspace_id,
             order_by: [desc: project.inserted_at],
             limit: 1
           )
         ) do
      nil -> create_visibility_project!(workspace_id, site)
      project -> project
    end
  end

  @spec create_visibility_project!(String.t(), Site.t()) :: VisibilityProject.t()
  defp create_visibility_project!(workspace_id, %Site{} = site) do
    case Service.create_visibility_project(%{workspace_id: workspace_id}, %{
           "site_id" => site.id,
           "brand_domain" => site.primary_domain,
           "keywords" => [site.name]
         }) do
      {:ok, project} -> project
      {:error, reason} -> raise "failed to create visibility project: #{inspect(reason)}"
    end
  end
end
