defmodule AutopublishAi.Api.SiteInspector.HttpProviderTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.SiteInspector.HttpProvider

  setup do
    original_req_defaults = Req.default_options()

    on_exit(fn ->
      Req.default_options(original_req_defaults)
    end)

    :ok
  end

  test "inspect_site normalizes discovered pages and reports visible issues" do
    stub_name = __MODULE__.SiteInspectorStub
    long_body = Enum.join(List.duplicate("coverage", 260), " ")

    Req.Test.stub(stub_name, fn conn ->
      case {conn.method, conn.request_path} do
        {"GET", path} when path in [nil, "/"] ->
          Req.Test.html(
            conn,
            """
            <html>
              <head>
                <title>Example Home</title>
                <meta name="description" content="A useful home page">
              </head>
              <body>
                <h1>Welcome</h1>
                <p>#{long_body}</p>
                <a href="/pricing">Pricing</a>
              </body>
            </html>
            """
          )

        {"GET", "/sitemap.xml"} ->
          Req.Test.html(
            conn,
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <urlset>
              <url><loc>https://example.com/pricing</loc></url>
              <url><loc>https://example.com/about</loc></url>
            </urlset>
            """
          )

        {"GET", "/pricing"} ->
          Req.Test.html(
            conn,
            """
            <html>
              <head><title>Pricing</title></head>
              <body>
                <p>Pricing page</p>
                <a href="/">Home</a>
              </body>
            </html>
            """
          )

        {"GET", "/about"} ->
          conn
          |> Plug.Conn.put_status(404)
          |> Req.Test.text("not found")
      end
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} = HttpProvider.inspect_site("https://example.com", page_limit: 3)

    assert result["summary"] == "Inspected 2 pages from example.com"
    assert result["pages_crawled"] == 2
    assert result["pages_requested"] == 3
    assert result["metadata_issues"] == 1
    assert result["internal_link_issues"] == 0
    assert result["broken_pages"] == 1
    assert result["avg_word_count"] > 100

    assert Enum.any?(result["content_gaps"], fn page ->
             page["url"] == "https://example.com/pricing"
           end)

    assert Enum.any?(result["pages"], fn page ->
             page["url"] == "https://example.com/about" and page["status"] == 404
           end)
  end
end
