defmodule AutopublishAiWeb.LucideIcon do
  @moduledoc false

  @spec render(map(), String.t()) :: Phoenix.LiveView.Rendered.t()
  def render(assigns, base_class) when is_map(assigns) and is_binary(base_class) do
    name = Map.fetch!(assigns, :name)
    icon_name = lucide_icon_name!(name)

    assigns =
      Map.take(assigns, [:__changed__])
      |> Map.merge(%{
        class: merge_classes(base_class, Map.get(assigns, :class)),
        aria_hidden: "true",
        focusable: "false"
      })

    apply(Lucideicons, icon_name, [assigns])
  end

  @spec lucide_icon_name!(String.t()) :: atom()
  def lucide_icon_name!(name) when is_binary(name) do
    normalized_name = String.replace(name, "-", "_")

    case Enum.find(Lucideicons.icon_names(), fn icon_name ->
           Atom.to_string(icon_name) == normalized_name
         end) do
      nil ->
        raise ArgumentError, "unsupported lucide icon: #{inspect(name)}"

      icon_name ->
        icon_name
    end
  end

  def lucide_icon_name!(name) do
    raise ArgumentError, "unsupported lucide icon: #{inspect(name)}"
  end

  @spec merge_classes(String.t(), String.t() | nil) :: String.t()
  defp merge_classes(base_class, nil), do: base_class
  defp merge_classes(base_class, ""), do: base_class

  defp merge_classes(base_class, class) when is_binary(class) do
    base_class <> " " <> String.trim(class)
  end
end
