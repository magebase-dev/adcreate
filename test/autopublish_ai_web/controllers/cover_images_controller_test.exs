defmodule AutopublishAiWeb.CoverImagesControllerTest do
  use AutopublishAiWeb.ConnCase, async: true

  test "GET /cover/:slug returns a cacheable SVG cover image", %{conn: conn} do
    conn =
      get(
        conn,
        "/cover/landing",
        kind: "cover",
        page: "article",
        variant: "card",
        slug: "landing",
        title: "Growth on Autopilot",
        description: "Fresh content without manual handoffs",
        site: "AutoPublish AI",
        seed: "landing-seed"
      )

    body = response(conn, 200)

    assert body =~ "<svg"
    assert body =~ "linearGradient"
    refute body =~ "Growth on Autopilot"
    refute body =~ "Fresh content without manual handoffs"
    assert get_resp_header(conn, "content-type") |> List.first() =~ "image/svg+xml"
    assert get_resp_header(conn, "cache-control") |> List.first() =~ "s-maxage=86400"
  end
end
