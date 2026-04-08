defmodule AutopublishAiWeb.ThemeDemoPreviewTest do
  use AutopublishAiWeb.ConnCase, async: true

  test "organic demo preview renders populated fake articles", %{conn: conn} do
    conn = get(conn, "/preview/organic-demo")
    html = html_response(conn, 200)

    assert html =~ "Verdant Atlas"
    assert html =~ "Field guides for agencies shipping managed blogs"
    assert html =~ "How Northstar launched a branded blog in one afternoon"
    assert html =~ "/preview/organic-demo/posts/how-northstar-launched-a-branded-blog"
  end

  test "highway demo preview renders populated fake articles", %{conn: conn} do
    conn = get(conn, "/preview/highway/highway-demo")
    html = html_response(conn, 200)

    assert html =~ "Signal Ledger"
    assert html =~ "Operational playbooks for high-volume publishing teams"
    assert html =~ "What a publish queue should show before you automate approvals"
    assert html =~ "/preview/highway/highway-demo/posts/what-a-publish-queue-should-show"
  end

  test "brute demo preview renders populated fake articles", %{conn: conn} do
    conn = get(conn, "/preview/brute/brute-demo")
    html = html_response(conn, 200)

    assert html =~ "Brute Bulletin"
    assert html =~ "Big blocks. Loud headlines. Fast reading."
    assert html =~ "Why bold editorial layouts still convert readers into subscribers"

    assert html =~
             "/preview/brute/brute-demo/posts/why-bold-editorial-layouts-still-convert-readers-into-subscribers"

    assert html =~ ~s(href="/auth?mode=register")
  end

  test "transact demo preview renders populated fake articles", %{conn: conn} do
    conn = get(conn, "/preview/transact/transact-demo")
    html = html_response(conn, 200)

    assert html =~ "Synapse"
    assert html =~ "Featured Posts"
    assert html =~ "Welcome to Synapse!"

    assert html =~
             "/preview/transact/transact-demo/posts/how-operators-build-a-newsroom-that-keeps-publishing"

    assert html =~ ~s(href="/auth?mode=register")
  end
end
