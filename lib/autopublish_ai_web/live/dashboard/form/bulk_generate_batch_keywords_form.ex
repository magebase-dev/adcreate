defmodule AutopublishAiWeb.Dashboard.BulkGenerateBatchKeywordsForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  @selection_modes ["chips", "ai"]
  @target_word_count_options [700, 2000]
  @images_per_article_options [1, 3, 5]
  @visual_source_options ["ai", "stock"]

  embedded_schema do
    field :selection_mode, :string, default: "chips"
    field :keywords_csv, :string
    field :article_count, :integer, default: 1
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
      |> put_default("selection_mode", "chips")
      |> put_default("article_count", 1)
      |> put_default("target_word_count", 2000)
      |> put_default("images_per_article", 1)
      |> put_default("visual_source", "ai")
      |> put_default("country", "US")
      |> put_default("locale", "en-US")

    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :bulk_keywords)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [
      :selection_mode,
      :keywords_csv,
      :article_count,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :country,
      :locale
    ])
    |> validate_required([
      :selection_mode,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source,
      :country,
      :locale
    ])
    |> validate_inclusion(:selection_mode, @selection_modes)
    |> validate_inclusion(:target_word_count, @target_word_count_options)
    |> validate_inclusion(:images_per_article, @images_per_article_options)
    |> validate_inclusion(:visual_source, @visual_source_options)
    |> validate_number(:article_count, greater_than: 0)
    |> validate_keywords_or_article_count()
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}

  @spec validate_keywords_or_article_count(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp validate_keywords_or_article_count(changeset) do
    case get_field(changeset, :selection_mode) do
      "chips" ->
        if normalize_text(get_field(changeset, :keywords_csv)) == "" do
          add_error(changeset, :keywords_csv, "select at least one keyword before generating")
        else
          changeset
        end

      "ai" ->
        if get_field(changeset, :article_count) in [nil, 0] do
          add_error(changeset, :article_count, "enter how many articles to generate")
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

  @spec put_default(map(), String.t(), term()) :: map()
  defp put_default(attrs, key, default) do
    Map.update(attrs, key, default, fn value ->
      if value in [nil, ""], do: default, else: value
    end)
  end
end
