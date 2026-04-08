defmodule AutopublishAiWeb.Dashboard.IntegrationForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :token, :string
    field :base_url, :string
    field :label, :string
    field :default_status, :string
  end

  @spec form(map(), term(), String.t() | nil) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil, provider \\ nil) do
    %__MODULE__{}
    |> changeset(attrs, provider)
    |> maybe_put_action(action)
    |> to_form(as: :integration)
  end

  @spec changeset(%__MODULE__{}, map(), String.t() | nil) :: Ecto.Changeset.t()
  def changeset(form, attrs, provider \\ nil) do
    form
    |> cast(attrs, [:token, :base_url, :label, :default_status])
    |> validate_required([:base_url, :label, :default_status])
    |> maybe_validate_token(provider)
    |> validate_length(:label, min: 2, max: 120)
    |> validate_inclusion(:default_status, ["draft", "publish"])
    |> validate_change(:base_url, fn :base_url, value ->
      if FormValidators.http_url?(value) do
        []
      else
        [base_url: "must be a valid http or https URL"]
      end
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec maybe_validate_token(Ecto.Changeset.t(), String.t() | nil) :: Ecto.Changeset.t()
  defp maybe_validate_token(changeset, provider) when provider in ["managed", :managed],
    do: changeset

  defp maybe_validate_token(changeset, _provider) do
    changeset
    |> validate_required([:token])
    |> validate_length(:token, min: 8)
  end
end
