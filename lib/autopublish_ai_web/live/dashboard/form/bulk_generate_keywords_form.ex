defmodule AutopublishAiWeb.Dashboard.BulkGenerateKeywordsForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  @selection_modes ["chips", "ai"]

  embedded_schema do
    field :selection_mode, :string, default: "chips"
    field :keywords_csv, :string
    field :cadence, :string, default: "now"
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    attrs = put_default(attrs, "selection_mode", "chips")

    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :bulk_keywords)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:selection_mode, :keywords_csv, :cadence])
    |> validate_required([:selection_mode])
    |> validate_inclusion(:selection_mode, @selection_modes)
    |> validate_inclusion(:cadence, ["now", "hourly", "daily", "weekly", "monthly"])
    |> validate_selected_keywords()
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec validate_selected_keywords(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp validate_selected_keywords(changeset) do
    case get_field(changeset, :selection_mode) do
      "chips" ->
        if normalize_text(get_field(changeset, :keywords_csv)) == "" do
          add_error(
            changeset,
            :keywords_csv,
            "select at least one keyword chip or switch to AI pick"
          )
        else
          changeset
        end

      _mode ->
        changeset
    end
  end

  @spec normalize_text(String.t() | nil) :: String.t()
  defp normalize_text(value) when is_binary(value), do: String.trim(value)

  defp normalize_text(_value), do: ""

  @spec put_default(map(), String.t(), String.t()) :: map()
  defp put_default(attrs, key, default) do
    Map.update(attrs, key, default, fn value ->
      if value in [nil, ""], do: default, else: value
    end)
  end
end
