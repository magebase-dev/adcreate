defmodule AutopublishAi.Api.YouTubeKeywordExtractorTest do
  use ExUnit.Case, async: false

  import Plug.Conn

  alias AutopublishAi.Api.YouTubeKeywordExtractor

  defmodule StubYouTubeMetadataProvider do
    @behaviour AutopublishAi.Api.YouTubeMetadata

    @impl true
    def fetch("https://www.youtube.com/watch?v=abc123") do
      {:ok,
       %{
         video_id: "abc123",
         title: "How to Build an AI Content Engine",
         channel_name: "SEO Systems",
         canonical_url: "https://www.youtube.com/watch?v=abc123"
       }}
    end

    def fetch("https://www.youtube.com/watch?v=broken"),
      do: {:error, :youtube_metadata_request_failed}

    def fetch(_url), do: {:error, :invalid_youtube_url}
  end

  defmodule PlaylistPlug do
    @spec init(term()) :: term()
    def init(opts), do: opts

    @spec call(Plug.Conn.t(), term()) :: Plug.Conn.t()
    def call(conn, _opts) do
      case conn.request_path do
        "/playlist" ->
          conn
          |> put_resp_content_type("text/html")
          |> send_resp(
            200,
            """
            <html>
              <head>
                <meta property=\"og:title\" content=\"Workflow Rank Builder\" />
                <meta property=\"og:description\" content=\"SEO Briefs\" />
                <title>Draft Queue</title>
              </head>
            </html>
            """
          )

        "/playlist-error" ->
          send_resp(conn, 500, "upstream error")

        _ ->
          send_resp(conn, 404, "missing")
      end
    end
  end

  setup_all do
    listener_pid =
      start_supervised!(
        Bandit.child_spec(
          plug: PlaylistPlug,
          ip: {127, 0, 0, 1},
          port: 0
        )
      )

    {:ok, {_address, port}} = ThousandIsland.listener_info(listener_pid)

    original_provider = Application.get_env(:autopublish_ai, :youtube_metadata_provider)
    Application.put_env(:autopublish_ai, :youtube_metadata_provider, StubYouTubeMetadataProvider)

    on_exit(fn ->
      if original_provider do
        Application.put_env(:autopublish_ai, :youtube_metadata_provider, original_provider)
      else
        Application.delete_env(:autopublish_ai, :youtube_metadata_provider)
      end
    end)

    {:ok, playlist_base_url: "http://127.0.0.1:#{port}"}
  end

  describe "playlist_url?/1" do
    test "accepts youtube playlist urls" do
      assert YouTubeKeywordExtractor.playlist_url?("https://www.youtube.com/playlist?list=PL123")

      assert YouTubeKeywordExtractor.playlist_url?(
               "https://www.youtube.com/watch?v=abc123&list=PL123"
             )

      refute YouTubeKeywordExtractor.playlist_url?("https://www.youtube.com/watch?v=abc123")
    end
  end

  describe "keywords_from_texts/1" do
    test "extracts normalized keyword tokens from titles and descriptions" do
      keywords =
        YouTubeKeywordExtractor.keywords_from_texts([
          "How to Build an AI Content Engine",
          "AutoPublish AI for SEO Teams"
        ])

      assert keywords == ["build", "ai", "content", "engine", "autopublish", "seo", "teams"]
    end
  end

  describe "keywords_from_html/1" do
    test "extracts tokens from playlist metadata" do
      {:ok, document} =
        Floki.parse_document("""
        <html>
          <head>
            <meta property=\"og:title\" content=\"Ranking Workflow\" />
            <meta property=\"og:description\" content=\"Topic Clusters\" />
            <title>AI SEO</title>
          </head>
        </html>
        """)

      assert YouTubeKeywordExtractor.keywords_from_html(document) == [
               "ranking",
               "workflow",
               "topic",
               "clusters",
               "ai",
               "seo"
             ]
    end
  end

  describe "keywords_from_text/1" do
    test "returns an empty list for nil text" do
      assert YouTubeKeywordExtractor.keywords_from_text(nil) == []
    end
  end

  describe "extract/1" do
    test "returns an error when no urls are provided" do
      assert {:error, :no_keywords_extracted} = YouTubeKeywordExtractor.extract("")
      assert {:error, :no_keywords_extracted} = YouTubeKeywordExtractor.extract([])
    end

    test "uses the configured metadata provider for video urls" do
      assert {:ok, keywords} =
               YouTubeKeywordExtractor.extract([" https://www.youtube.com/watch?v=abc123 "])

      assert keywords == ["build", "ai", "content", "engine", "seo", "systems"]
    end

    test "returns provider errors for non-playlist urls" do
      assert {:error, :youtube_metadata_request_failed} =
               YouTubeKeywordExtractor.extract("https://www.youtube.com/watch?v=broken")
    end

    test "fetches playlist keywords from html metadata", %{playlist_base_url: playlist_base_url} do
      assert {:ok, keywords} =
               YouTubeKeywordExtractor.extract("#{playlist_base_url}/playlist?list=PL123")

      assert keywords == ["workflow", "rank", "builder", "seo", "briefs", "draft", "queue"]
    end

    test "returns playlist request errors for non-success responses", %{
      playlist_base_url: playlist_base_url
    } do
      assert {:error, :youtube_playlist_request_failed} =
               YouTubeKeywordExtractor.extract("#{playlist_base_url}/playlist-error?list=PL123")
    end
  end
end
