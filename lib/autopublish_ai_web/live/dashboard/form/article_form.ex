defmodule AutopublishAiWeb.Dashboard.ArticleForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  @target_word_count_options [700, 2000]
  @images_per_article_options [1, 3, 5]
  @visual_source_options ["ai", "stock"]

  embedded_schema do
    field :title, :string
    field :slug, :string
    field :keywords_csv, :string
    field :target_word_count, :integer, default: 2000
    field :generation_model, :string
    field :images_per_article, :integer, default: 1
    field :visual_source, :string, default: "ai"
  end

  @spec form(map(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, action \\ nil) do
    attrs =
      attrs
      |> put_default("images_per_article", 1)
      |> put_default("visual_source", "ai")

    %__MODULE__{}
    |> changeset(attrs)
    |> maybe_put_action(action)
    |> to_form(as: :article)
  end

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(form, attrs) do
    form
    |> cast(attrs, [
      :title,
      :slug,
      :keywords_csv,
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source
    ])
    |> validate_required([
      :target_word_count,
      :generation_model,
      :images_per_article,
      :visual_source
    ])
    |> validate_inclusion(:target_word_count, @target_word_count_options)
    |> validate_inclusion(:images_per_article, @images_per_article_options)
    |> validate_inclusion(:visual_source, @visual_source_options)
    |> validate_length(:generation_model, min: 3, max: 120)
    |> maybe_generate_slug_from_title()
    |> validate_primary_keyword_or_keyword_selection()
    |> validate_optional_title_length()
  end

  @spec maybe_generate_slug_from_title(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp maybe_generate_slug_from_title(changeset) do
    case normalize_text(get_field(changeset, :title)) do
      "" ->
        changeset

      title ->
        put_change(changeset, :slug, slugify_title(title))
    end
  end

  @spec validate_primary_keyword_or_keyword_selection(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp validate_primary_keyword_or_keyword_selection(changeset) do
    title = changeset |> get_field(:title) |> normalize_text()
    keywords_csv = changeset |> get_field(:keywords_csv) |> normalize_text()

    if title == "" and keywords_csv == "" do
      add_error(
        changeset,
        :keywords_csv,
        "select at least one keyword from the library or enter a primary keyword"
      )
    else
      changeset
    end
  end

  @spec validate_optional_title_length(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp validate_optional_title_length(changeset) do
    case normalize_text(get_field(changeset, :title)) do
      "" -> changeset
      _title -> validate_length(changeset, :title, min: 3, max: 200)
    end
  end

  @spec normalize_text(String.t() | nil) :: String.t()
  defp normalize_text(value) when is_binary(value), do: String.trim(value)

  defp normalize_text(_value), do: ""

  @spec slugify_title(String.t()) :: String.t()
  defp slugify_title(title) do
    case Slug.slugify(title) do
      nil -> ""
      slug -> String.trim(slug, "-")
    end
  end

  @spec put_default(map(), String.t(), term()) :: map()
  defp put_default(attrs, key, default) do
    Map.update(attrs, key, default, fn value ->
      if value in [nil, ""], do: default, else: value
    end)
  end

  @spec maybe_put_action(Ecto.Changeset.t(), term()) :: Ecto.Changeset.t()
  defp maybe_put_action(changeset, nil), do: changeset

  defp maybe_put_action(changeset, action), do: %{changeset | action: action}
end
