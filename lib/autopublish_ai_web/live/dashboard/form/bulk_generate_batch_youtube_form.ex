defmodule AutopublishAiWeb.Dashboard.BulkGenerateBatchYoutubeForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAiWeb.FormValidators

  @target_word_count_options [700, 2000]
  @images_per_article_options [1, 3, 5]
  @visual_source_options ["ai", "stock"]

  embedded_schema do
    field :urls, :string
    field :target_word_count, :integer, default: 2000
    field :generation_model, :string
    field :images_per_article, :integer, default: 1
    field :visual_source, :string, default: "ai"
    field :country, :string, default: "US"
    field :locale, :string, default: "en-US"
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    attrs =
      attrs
      |> put_default("target_word_count", 2000)
      |> put_default("images_per_article", 1)
      |> put_default("visual_source", "ai")
      |> put_default("country", "US")
      |> put_default("locale", "en-US")

    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :bulk_youtube)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [
      :urls,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :country,
      :locale
    ])
    |> validate_required([
      :urls,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :country,
      :locale
    ])
    |> validate_inclusion(:target_word_count, @target_word_count_options)
    |> validate_inclusion(:images_per_article, @images_per_article_options)
    |> validate_inclusion(:visual_source, @visual_source_options)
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

  @spec put_default(map(), String.t(), term()) :: map()
  defp put_default(attrs, key, default) do
    Map.update(attrs, key, default, fn value ->
      if value in [nil, ""], do: default, else: value
    end)
  end
end
