defmodule AutopublishAiWeb.RobotsControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  test "GET /robots.txt returns crawl instructions and the sitemap link", %{conn: conn} do
    conn = get(conn, "/robots.txt")

    assert response(conn, 200) =~ "User-agent: *"
    assert response(conn, 200) =~ "Allow: /"
    assert response(conn, 200) =~ "Sitemap: http://localhost:4002/sitemap.xml"
    assert get_resp_header(conn, "content-type") |> List.first() =~ "text/plain"
  end
end
