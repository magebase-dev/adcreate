defmodule AutopublishAiWeb.Dashboard.GscConnectForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :site_domain, :string
    field :blog_domain, :string
    field :connect_site_domain, :boolean, default: true
    field :connect_blog_domain, :boolean, default: true
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :gsc_connect)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:site_domain, :blog_domain, :connect_site_domain, :connect_blog_domain])
    |> validate_required([:site_domain, :blog_domain])
    |> validate_change(:site_domain, fn :site_domain, value ->
      if FormValidators.hostname_or_http_url?(value) do
        []
      else
        [site_domain: "must be a valid hostname or http(s) URL"]
      end
    end)
    |> validate_change(:blog_domain, fn :blog_domain, value ->
      if FormValidators.hostname_or_http_url?(value) do
        []
      else
        [blog_domain: "must be a valid hostname or http(s) URL"]
      end
    end)
    |> validate_at_least_one_property()
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec validate_at_least_one_property(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp validate_at_least_one_property(changeset) do
    if get_field(changeset, :connect_site_domain) || get_field(changeset, :connect_blog_domain) do
      changeset
    else
      add_error(changeset, :connect_blog_domain, "select at least one Search Console property")
    end
  end
end
