defmodule AutopublishAiWeb.Dashboard.KeywordResearchForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  embedded_schema do
    field :locale, :string
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :keyword_research)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:locale])
    |> validate_required([:locale])
    |> validate_inclusion(:locale, ["en-US", "en-GB", "en-CA", "en-AU"])
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
