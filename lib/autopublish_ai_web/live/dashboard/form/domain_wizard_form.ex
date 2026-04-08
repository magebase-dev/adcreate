defmodule AutopublishAiWeb.Dashboard.DomainWizardForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  @dns_providers ["manual"]

  embedded_schema do
    field :domain, :string
    field :dns_provider, :string, default: "manual"
    field :cloudflare_zone_id, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :domain_wizard)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:domain, :dns_provider, :cloudflare_zone_id])
    |> validate_required([:domain, :dns_provider])
    |> validate_length(:domain, min: 2, max: 253)
    |> validate_inclusion(:dns_provider, @dns_providers)
    |> validate_change(:domain, fn :domain, value ->
      if FormValidators.hostname_or_http_url?(value) do
        []
      else
        [domain: "must be a valid hostname or http(s) URL"]
      end
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
