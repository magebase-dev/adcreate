defmodule AutopublishAiWeb.LucideIconTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.LucideIcon
  alias AutopublishAiWeb.UIIcons

  test "ui_icon renders without an explicit class and preserves the base class" do
    html = render_component(&UIIcons.ui_icon/1, %{name: "search"})

    assert html =~ "ui-icon"
    assert html =~ "lucide-search"
    refute html =~ "class=\"ui-icon \""
  end

  test "ui_icon renders with an empty class without adding extra whitespace" do
    html = render_component(&UIIcons.ui_icon/1, %{name: "grid", class: ""})

    assert html =~ "ui-icon"
    assert html =~ "lucide-grid"
  end

  test "lucide_icon_name!/1 normalizes kebab-case names and rejects unknown icons" do
    assert LucideIcon.lucide_icon_name!("chevron-down") == :chevron_down

    assert_raise ArgumentError, ~r/unsupported lucide icon: "missing-icon"/, fn ->
      LucideIcon.lucide_icon_name!("missing-icon")
    end
  end
end
