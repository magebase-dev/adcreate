defmodule AutopublishAiWeb.UIIconsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.UIIcons

  test "ui_icon renders a Lucide-backed search icon" do
    html =
      render_component(&UIIcons.ui_icon/1, %{
        name: "search",
        class: "theme-search__trigger-icon"
      })

    assert html =~ "ui-icon"
    assert html =~ "theme-search__trigger-icon"
    assert html =~ "lucide-search"
  end

  test "ui_icon renders the dashboard grid icon" do
    html =
      render_component(&UIIcons.ui_icon/1, %{
        name: "grid",
        class: "db-icon"
      })

    assert html =~ "db-icon"
    assert html =~ "lucide-grid"
  end
end
