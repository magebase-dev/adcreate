defmodule AutopublishAiWeb.Dashboard.WorkspaceSettingsForm do
  @moduledoc false

  use Ecto.Schema

  import Ecto.Changeset
  import Phoenix.Component, only: [to_form: 2]

  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAiWeb.FormValidators

  @article_length_options ["Long (2,000 words)", "Medium (1,500 words)", "Short (800 words)"]
  @writing_style_options ["Professional", "Conversational", "Educational"]
  @image_style_options [
    "Abstract / Editorial",
    "Photorealistic",
    "Illustrative",
    "None (no images)"
  ]
  @visual_source_options ["ai", "stock"]
  @images_per_article_options [1, 3, 5]
  @default_image_style "Abstract / Editorial"
  @default_visual_source "ai"
  @default_images_per_article 1

  embedded_schema do
    field :brand_name, :string
    field :website_url, :string
    field :brand_overview, :string
    field :key_features, :string
    field :primary_audience, :string
    field :secondary_audience, :string
    field :article_length, :string
    field :writing_style, :string
    field :ai_model, :string
    field :image_style, :string
    field :visual_source, :string
    field :images_per_article, :integer
  end

  @spec form(map(), String.t(), String.t(), term()) :: Phoenix.HTML.Form.t()
  def form(attrs \\ %{}, plan_key \\ "free", tab \\ "audiences", action \\ nil) do
    attrs =
      attrs
      |> put_default("image_style", @default_image_style)
      |> put_default("visual_source", @default_visual_source)
      |> put_default("images_per_article", @default_images_per_article)

    %__MODULE__{}
    |> changeset(attrs, plan_key, tab)
    |> maybe_put_action(action)
    |> to_form(as: :settings)
  end

  @spec changeset(%__MODULE__{}, map(), String.t(), String.t()) :: Ecto.Changeset.t()
  def changeset(form, attrs, plan_key, tab) do
    form
    |> cast(attrs, [
      :brand_name,
      :website_url,
      :brand_overview,
      :key_features,
      :primary_audience,
      :secondary_audience,
      :article_length,
      :writing_style,
      :ai_model,
      :image_style,
      :visual_source,
      :images_per_article
    ])
    |> validate_tab(tab, plan_key)
  end

  @spec validate_tab(Ecto.Changeset.t(), String.t(), String.t()) :: Ecto.Changeset.t()
  defp validate_tab(changeset, "brand", _plan_key) do
    changeset
    |> validate_required([:brand_name, :website_url])
    |> validate_length(:brand_name, min: 2, max: 120)
    |> validate_change(:website_url, fn :website_url, value ->
      if FormValidators.http_url?(value) do
        []
      else
        [website_url: "must be a valid http or https URL"]
      end
    end)
  end

  defp validate_tab(changeset, "audiences", _plan_key) do
    validate_required(changeset, [:primary_audience])
  end

  defp validate_tab(changeset, "content-options", plan_key) do
    changeset
    |> validate_required([:article_length, :writing_style, :ai_model])
    |> validate_inclusion(:article_length, @article_length_options)
    |> validate_inclusion(:writing_style, @writing_style_options)
    |> validate_inclusion(:ai_model, ArticleGeneration.available_models_for_plan(plan_key))
  end

  defp validate_tab(changeset, "image-generation", _plan_key) do
    changeset
    |> validate_required([:image_style, :visual_source, :images_per_article])
    |> validate_inclusion(:image_style, @image_style_options)
    |> validate_inclusion(:visual_source, @visual_source_options)
    |> validate_inclusion(:images_per_article, @images_per_article_options)
  end

  defp validate_tab(changeset, _tab, _plan_key), do: changeset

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
