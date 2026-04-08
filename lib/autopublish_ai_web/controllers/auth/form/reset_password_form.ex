defmodule AutopublishAiWeb.Auth.ResetPasswordForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  embedded_schema do
    field :token, :string
    field :password, :string
    field :password_confirmation, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :reset_password)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:token, :password, :password_confirmation])
    |> validate_required([:token, :password, :password_confirmation])
    |> validate_length(:password, min: 8)
    |> validate_confirmation(:password, required: true)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
