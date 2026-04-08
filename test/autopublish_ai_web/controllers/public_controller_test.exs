defmodule AutopublishAiWeb.PublicControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  describe "GET /" do
    test "sets the locale from Accept-Language on public pages", %{conn: conn} do
      conn =
        conn
        |> Plug.Conn.put_req_header("accept-language", "es-ES,es;q=0.9,en;q=0.8")
        |> get("/")

      html = html_response(conn, 200)

      assert html =~ ~s(<html lang="es")
      assert get_session(conn, :locale) == "es"
    end

    test "renders the redesigned landing flow with illustration-led sections", %{conn: conn} do
      html = conn |> get("/") |> html_response(200)

      assert html =~ ~s(data-page="landing")
      assert html =~ ~s(class="landing-section landing-section--hero")
      assert html =~ "Managed client blogs that publish on autopilot."
      assert html =~ "Start your first site →"
      assert html =~ "/images/app-preview.svg"
      assert html =~ "lucide-trending-up"
      assert html =~ "lucide-x"
      assert html =~ "lucide-briefcase-business"
      assert html =~ "Yes — WordPress, Shopify, and Ghost are supported as publish destinations."
      assert html =~ "Lina Ortiz"
      assert html =~ "What people ask before starting."
    end

    test "keeps the pricing contract copy on the landing page", %{conn: conn} do
      html = conn |> get("/") |> html_response(200)

      assert html =~ "Price per site. Profit per client."
      assert html =~ "Unlock frontier models →"
      assert html =~ "Run your entire agency on this →"
      assert html =~ "How does per-site pricing work?"
      assert html =~ "Can I publish to WordPress or Shopify?"
    end
  end
end
