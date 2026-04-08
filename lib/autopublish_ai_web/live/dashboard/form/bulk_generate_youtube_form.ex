defmodule AutopublishAiWeb.Dashboard.BulkGenerateYoutubeForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  embedded_schema do
    field :urls, :string
    field :cadence, :string, default: "now"
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :bulk_youtube)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [:urls, :cadence])
    |> validate_required([:urls])
    |> validate_inclusion(:cadence, ["now", "hourly", "daily", "weekly", "monthly"])
    |> validate_change(:urls, fn :urls, value ->
      if FormValidators.youtube_urls?(value) do
        []
      else
        [urls: "must contain one or more valid YouTube video or playlist URLs"]
      end
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
