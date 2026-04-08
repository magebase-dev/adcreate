defmodule AutopublishAiWeb.Dashboard.ThemeConfigForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  @theme_slugs ["organic", "highway", "brute", "transact"]

  embedded_schema do
    field :theme_slug, :string
    field :site_title, :string
    field :site_tagline, :string
    field :hero_title, :string
    field :hero_subtitle, :string
    field :subscribe_cta, :string
    field :nav_links_csv, :string
    field :footer_tagline, :string
    field :instagram_href, :string
    field :pinterest_href, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :theme_config)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [
      :theme_slug,
      :site_title,
      :site_tagline,
      :hero_title,
      :hero_subtitle,
      :subscribe_cta,
      :nav_links_csv,
      :footer_tagline,
      :instagram_href,
      :pinterest_href
    ])
    |> validate_required([:theme_slug, :site_title, :hero_title])
    |> validate_length(:site_title, min: 2, max: 120)
    |> validate_length(:hero_title, min: 2, max: 200)
    |> validate_inclusion(:theme_slug, @theme_slugs)
    |> validate_change(:instagram_href, fn :instagram_href, value ->
      if blank_or_http_url?(value) do
        []
      else
        [instagram_href: "must be a valid http or https URL"]
      end
    end)
    |> validate_change(:pinterest_href, fn :pinterest_href, value ->
      if blank_or_http_url?(value) do
        []
      else
        [pinterest_href: "must be a valid http or https URL"]
      end
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec blank_or_http_url?(String.t() | nil) :: boolean()
  defp blank_or_http_url?(nil), do: true

  defp blank_or_http_url?(value) when is_binary(value) do
    value = String.trim(value)
    value == "" or FormValidators.http_url?(value)
  end
end
