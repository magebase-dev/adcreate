defmodule AutopublishAiWeb.Auth.SignUpForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAi.Accounts
  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :name, :string
    field :email, :string
    field :password, :string
    field :password_confirmation, :string
    field :invite_token, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, _action \\ nil) do
    attrs
    |> Map.take(["name", "email", "password", "password_confirmation", "invite_token"])
    |> then(&Accounts.form_to_register_with_password(params: &1))
    |> to_form(as: "sign_up")
    |> rename_form("sign_up")
  end

  @spec rename_form(Phoenix.HTML.Form.t(), String.t()) :: Phoenix.HTML.Form.t()
  defp rename_form(%Phoenix.HTML.Form{} = form, name), do: %{form | name: name, id: name}

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:name, :email, :password, :password_confirmation, :invite_token])
    |> validate_required([:name, :email, :password, :password_confirmation])
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:password, min: 8)
    |> validate_confirmation(:password, required: true)
    |> validate_change(:email, fn :email, value ->
      if FormValidators.email?(value) do
        []
      else
        [email: "must be a valid email address"]
      end
    end)
  end
end
