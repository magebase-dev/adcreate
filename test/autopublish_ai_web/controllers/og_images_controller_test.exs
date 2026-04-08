defmodule AutopublishAiWeb.OgImagesControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  test "GET /og/:slug returns a cacheable SVG card", %{conn: conn} do
    conn =
      get(
        conn,
        "/og/landing",
        kind: "marketing",
        page: "landing",
        variant: "landing",
        slug: "landing",
        title: "Growth on Autopilot",
        description: "Fresh content without manual handoffs",
        site: "AutoPublish AI",
        cta: "Start free"
      )

    assert response(conn, 200) =~ "Growth on Autopilot"
    assert response(conn, 200) =~ "Fresh content without manual handoffs"
    assert response(conn, 200) =~ "AUTOPUBLISH AI"
    assert get_resp_header(conn, "content-type") |> List.first() =~ "image/svg+xml"
    assert get_resp_header(conn, "cache-control") |> List.first() =~ "s-maxage=86400"
  end
end
