defmodule AutopublishAiWeb.UIIcons do
  @moduledoc "Shared Lucide-backed SVG icons for public and dashboard surfaces."

  use AutopublishAiWeb, :html

  alias AutopublishAiWeb.LucideIcon

  attr :name, :string, required: true
  attr :class, :string, default: nil

  @spec ui_icon(map()) :: Phoenix.LiveView.Rendered.t()
  def ui_icon(assigns) do
    LucideIcon.render(assigns, "ui-icon")
  end
end
