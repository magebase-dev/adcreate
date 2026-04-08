defmodule AutopublishAiWeb.Auth.SignInForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAi.Accounts
  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :email, :string
    field :password, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, _action \\ nil) do
    attrs
    |> Map.take(["email", "password"])
    |> then(&Accounts.form_to_sign_in_with_password(params: &1))
    |> to_form(as: "sign_in")
    |> rename_form("sign_in")
  end

  @spec rename_form(Phoenix.HTML.Form.t(), String.t()) :: Phoenix.HTML.Form.t()
  defp rename_form(%Phoenix.HTML.Form{} = form, name), do: %{form | name: name, id: name}

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:email, :password])
    |> validate_required([:email, :password])
    |> validate_change(:email, fn :email, value ->
      if FormValidators.email?(value) do
        []
      else
        [email: "must be a valid email address"]
      end
    end)
  end
end
