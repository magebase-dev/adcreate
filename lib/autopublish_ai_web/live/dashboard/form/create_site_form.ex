defmodule AutopublishAiWeb.Dashboard.CreateSiteForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :name, :string
    field :slug, :string
    field :primary_domain, :string
    field :cms_type, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :create_site)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:name, :slug, :primary_domain, :cms_type])
    |> update_change(:slug, &normalize_slug/1)
    |> validate_required([:name, :slug, :primary_domain, :cms_type])
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:slug, min: 3, max: 63)
    |> validate_change(:slug, fn :slug, value ->
      if FormValidators.site_slug?(value) do
        []
      else
        [slug: "must use lowercase letters, numbers, and single hyphens only"]
      end
    end)
    |> validate_change(:primary_domain, fn :primary_domain, value ->
      if FormValidators.hostname_or_http_url?(value) do
        []
      else
        [primary_domain: "must be a valid hostname or http(s) URL"]
      end
    end)
    |> validate_inclusion(:cms_type, ["managed", "wordpress", "ghost", "shopify"])
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec normalize_slug(String.t() | nil) :: String.t() | nil
  defp normalize_slug(nil), do: nil
  defp normalize_slug(value), do: value |> String.trim() |> String.downcase()
end
