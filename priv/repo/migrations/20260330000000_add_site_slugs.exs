defmodule AutopublishAi.Repo.Migrations.AddSiteSlugs do
  use Ecto.Migration

  import Ecto.Query

  defmodule SiteRow do
    use Ecto.Schema

    @primary_key false
    schema "sites" do
      field :id, :binary_id
      field :name, :string
      field :primary_domain, :string
      field :slug, :string
    end
  end

  @spec up() :: :ok
  def up do
    alter table(:sites) do
      add(:slug, :text)
    end

    flush()

    repo().all(from(site in SiteRow, order_by: [asc: site.id]))
    |> Enum.reduce(MapSet.new(), fn site, used_slugs ->
      slug = unique_slug_for_site(site, used_slugs)
      site_id = Ecto.UUID.dump!(site.id)

      repo().query!("UPDATE sites SET slug = $1 WHERE id = $2", [slug, site_id])

      MapSet.put(used_slugs, slug)
    end)

    create unique_index(:sites, [:slug], where: "slug IS NOT NULL")
    :ok
  end

  @spec down() :: :ok
  def down do
    drop(index(:sites, [:slug], where: "slug IS NOT NULL"))

    alter table(:sites) do
      remove(:slug)
    end

    :ok
  end

  @spec unique_slug_for_site(SiteRow.t(), MapSet.t(String.t())) :: String.t()
  defp unique_slug_for_site(site, used_slugs) do
    base_slug =
      site.name
      |> normalize_slug()
      |> case do
        nil ->
          site.primary_domain
          |> normalize_slug()
          |> Kernel.||(
            raise("site #{site.id} cannot be backfilled without a name or primary_domain")
          )

        slug ->
          slug
      end

    if MapSet.member?(used_slugs, base_slug) do
      suffix = site.id |> String.replace("-", "") |> String.slice(0, 6)
      "#{base_slug}-#{suffix}"
    else
      base_slug
    end
  end

  @spec normalize_slug(String.t() | nil) :: String.t() | nil
  defp normalize_slug(nil), do: nil

  defp normalize_slug(value) do
    value
    |> String.trim()
    |> String.downcase()
    |> String.replace(~r/https?:\/\//, "")
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
    |> case do
      "" -> nil
      slug -> slug
    end
  end
end
