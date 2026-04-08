defmodule AutopublishAiWeb.Dashboard.SiteOnboardingForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :landing_page_url, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :site_onboarding)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:landing_page_url])
    |> validate_required([:landing_page_url])
    |> validate_change(:landing_page_url, fn :landing_page_url, value ->
      if FormValidators.http_url?(value) do
        []
      else
        [landing_page_url: "must be a valid http or https URL"]
      end
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
