defmodule AutopublishAiWeb.Dashboard.Pages.NewSitePageTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.NewSitePage

  defp create_site_form(values) do
    to_form(values, as: :create_site)
  end

  test "renders only supported CMS destinations" do
    html =
      render_component(&NewSitePage.page_new_site/1, %{
        create_site_form:
          create_site_form(%{
            "name" => "",
            "slug" => "",
            "primary_domain" => "",
            "cms_type" => "managed"
          })
      })

    assert html =~ "Managed blog (AutoPublish AI)"
    assert html =~ "WordPress"
    assert html =~ "Ghost"
    assert html =~ "Shopify"
    refute html =~ "Webflow"
  end
end
