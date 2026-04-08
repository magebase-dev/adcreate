defmodule AutopublishAi.Api.GoogleSearchConsole.HttpProviderTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.GoogleSearchConsole.HttpProvider

  setup do
    original_refresh_token = System.get_env("GOOGLE_SEARCH_CONSOLE_REFRESH_TOKEN")
    original_client_id = System.get_env("GOOGLE_OAUTH_CLIENT_ID")
    original_client_secret = System.get_env("GOOGLE_OAUTH_CLIENT_SECRET")
    original_req_defaults = Req.default_options()

    System.put_env("GOOGLE_SEARCH_CONSOLE_REFRESH_TOKEN", "test-refresh-token")
    System.put_env("GOOGLE_OAUTH_CLIENT_ID", "test-client-id")
    System.put_env("GOOGLE_OAUTH_CLIENT_SECRET", "test-client-secret")

    on_exit(fn ->
      restore_env("GOOGLE_SEARCH_CONSOLE_REFRESH_TOKEN", original_refresh_token)
      restore_env("GOOGLE_OAUTH_CLIENT_ID", original_client_id)
      restore_env("GOOGLE_OAUTH_CLIENT_SECRET", original_client_secret)
      Req.default_options(original_req_defaults)
    end)

    :ok
  end

  test "fetch_performance exchanges a refresh token and normalizes Search Console rows" do
    stub_name = __MODULE__.SearchConsoleStub
    counter = start_supervised!({Agent, fn -> 0 end})

    Req.Test.stub(stub_name, fn conn ->
      case {conn.method, conn.request_path} do
        {"POST", "/token"} ->
          Req.Test.json(conn, %{"access_token" => "test-access-token"})

        {"POST", path} ->
          if String.ends_with?(path, "/searchAnalytics/query") do
            request_index = Agent.get_and_update(counter, fn value -> {value, value + 1} end)

            case request_index do
              0 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{
                      "keys" => ["2026-03-01"],
                      "clicks" => 12,
                      "impressions" => 120,
                      "ctr" => 0.1,
                      "position" => 9.2
                    },
                    %{
                      "keys" => ["2026-03-02"],
                      "clicks" => 16,
                      "impressions" => 150,
                      "ctr" => 0.106,
                      "position" => 8.7
                    }
                  ]
                })

              1 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{
                      "keys" => ["https://example.com/pricing"],
                      "clicks" => 20,
                      "impressions" => 180,
                      "ctr" => 0.111,
                      "position" => 6.5
                    }
                  ]
                })

              2 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{
                      "keys" => ["example content automation"],
                      "clicks" => 18,
                      "impressions" => 160,
                      "ctr" => 0.1125,
                      "position" => 5.4
                    }
                  ]
                })
            end
          end
      end
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             HttpProvider.fetch_performance(
               "sc-domain:example.com",
               ~D[2026-03-01],
               ~D[2026-03-02]
             )

    assert result["daily_rows"] == [
             %{
               "date" => ~D[2026-03-01],
               "clicks" => 12,
               "impressions" => 120,
               "ctr" => 0.1,
               "average_position" => 9.2
             },
             %{
               "date" => ~D[2026-03-02],
               "clicks" => 16,
               "impressions" => 150,
               "ctr" => 0.106,
               "average_position" => 8.7
             }
           ]

    assert result["top_pages"] == [
             %{
               "url" => "https://example.com/pricing",
               "clicks" => 20,
               "impressions" => 180,
               "ctr" => 0.111,
               "average_position" => 6.5
             }
           ]

    assert result["top_queries"] == [
             %{
               "query" => "example content automation",
               "clicks" => 18,
               "impressions" => 160,
               "ctr" => 0.1125,
               "average_position" => 5.4
             }
           ]
  end

  test "fetch_performance fails loudly when the refresh token is missing" do
    System.delete_env("GOOGLE_SEARCH_CONSOLE_REFRESH_TOKEN")
    System.delete_env("GOOGLE_OAUTH_CLIENT_ID")
    System.delete_env("GOOGLE_OAUTH_CLIENT_SECRET")

    assert {:error, :gsc_refresh_token_missing} =
             HttpProvider.fetch_performance(
               "sc-domain:example.com",
               ~D[2026-03-01],
               ~D[2026-03-02]
             )
  end

  test "fetch_performance fails when the token exchange omits the access token" do
    stub_name = __MODULE__.MissingTokenStub

    Req.Test.stub(stub_name, fn conn ->
      assert conn.request_path == "/token"
      Req.Test.json(conn, %{"token_type" => "Bearer"})
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, {:gsc_token_response_missing_access_token, %{"token_type" => "Bearer"}}} =
             HttpProvider.fetch_performance(
               "sc-domain:example.com",
               ~D[2026-03-01],
               ~D[2026-03-02]
             )
  end

  test "fetch_performance returns query http errors from Search Console" do
    stub_name = __MODULE__.QueryHttpErrorStub

    Req.Test.stub(stub_name, fn conn ->
      case conn.request_path do
        "/token" ->
          Req.Test.json(conn, %{"access_token" => "test-access-token"})

        path when is_binary(path) ->
          if String.ends_with?(path, "/searchAnalytics/query") do
            conn
            |> Plug.Conn.put_status(503)
            |> Req.Test.json(%{"error" => "unavailable"})
          else
            raise "unexpected request path: #{inspect(path)}"
          end
      end
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:error, {:gsc_query_http_error, 503, %{"error" => "unavailable"}}} =
             HttpProvider.fetch_performance(
               "sc-domain:example.com",
               ~D[2026-03-01],
               ~D[2026-03-02]
             )
  end

  test "fetch_performance drops invalid rows and normalizes string counts" do
    stub_name = __MODULE__.NormalizationStub
    counter = start_supervised!({Agent, fn -> 0 end})

    Req.Test.stub(stub_name, fn conn ->
      case {conn.method, conn.request_path} do
        {"POST", "/token"} ->
          Req.Test.json(conn, %{"access_token" => "test-access-token"})

        {"POST", path} when is_binary(path) ->
          if String.ends_with?(path, "/searchAnalytics/query") do
            request_index = Agent.get_and_update(counter, fn value -> {value, value + 1} end)

            case request_index do
              0 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{
                      "keys" => ["2026-03-02"],
                      "clicks" => "9",
                      "impressions" => 75.0,
                      "ctr" => "0.12",
                      "position" => "4.5"
                    },
                    %{"keys" => ["not-a-date"], "clicks" => 1, "impressions" => 2}
                  ]
                })

              1 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{"keys" => ["   "], "clicks" => 1, "impressions" => 2},
                    %{
                      "keys" => ["https://example.com/blog"],
                      "clicks" => "7",
                      "impressions" => 90.0,
                      "ctr" => "0.11",
                      "position" => "6.0"
                    }
                  ]
                })

              2 ->
                Req.Test.json(conn, %{
                  "rows" => [
                    %{"keys" => [""], "clicks" => 1, "impressions" => 2},
                    %{
                      "keys" => ["content automation"],
                      "clicks" => 5.0,
                      "impressions" => "44",
                      "ctr" => 0.113,
                      "position" => 3
                    }
                  ]
                })
            end
          else
            raise "unexpected request path: #{inspect(path)}"
          end
      end
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    assert {:ok, result} =
             HttpProvider.fetch_performance(
               "sc-domain:example.com",
               ~D[2026-03-01],
               ~D[2026-03-02]
             )

    assert result["daily_rows"] == [
             %{
               "date" => ~D[2026-03-02],
               "clicks" => 9,
               "impressions" => 75,
               "ctr" => 0.12,
               "average_position" => 4.5
             }
           ]

    assert result["top_pages"] == [
             %{
               "url" => "https://example.com/blog",
               "clicks" => 7,
               "impressions" => 90,
               "ctr" => 0.11,
               "average_position" => 6.0
             }
           ]

    assert result["top_queries"] == [
             %{
               "query" => "content automation",
               "clicks" => 5,
               "impressions" => 44,
               "ctr" => 0.113,
               "average_position" => 3.0
             }
           ]
  end

  @spec restore_env(String.t(), String.t() | nil) :: :ok
  defp restore_env(name, nil) do
    System.delete_env(name)
    :ok
  end

  defp restore_env(name, value) do
    System.put_env(name, value)
    :ok
  end
end
