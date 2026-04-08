defmodule AutopublishAi.Integrations.Cms.WordPress do
  @moduledoc "WordPress REST API adapter for integration testing and publishing."

  alias AutopublishAi.Integrations.HttpClient

  @spec test_connection!(map()) :: map()
  def test_connection!(connection) do
    base_url = normalize_base_url!(connection)

    response =
      HttpClient.request(:get, "#{base_url}/wp-json", headers: auth_headers(connection))
      |> HttpClient.require_success!("wordpress_test_connection")

    %{
      provider: "wordpress",
      status: "connected",
      metadata: %{name: get_in(response.body, ["name"]), url: get_in(response.body, ["url"])}
    }
  end

  @spec publish_post!(map(), map(), String.t()) :: map()
  def publish_post!(connection, article, target_status) do
    base_url = normalize_base_url!(connection)

    payload = %{
      "title" => article.title,
      "content" => article.content_html || article.content_markdown || "",
      "status" => to_wordpress_status(target_status),
      "slug" => article.slug,
      "excerpt" => article.meta_description || ""
    }

    response =
      HttpClient.request(:post, "#{base_url}/wp-json/wp/v2/posts",
        headers: auth_headers(connection),
        json: payload,
        receive_timeout: 20_000
      )
      |> HttpClient.require_success!("wordpress_publish_post")

    %{
      external_post_id: Integer.to_string(response.body["id"]),
      external_url: response.body["link"],
      provider_response: response.body
    }
  end

  @spec auth_headers(map()) :: [{String.t(), String.t()}]
  defp auth_headers(connection) do
    credentials = Map.get(connection, :encrypted_credentials) || %{}

    cond do
      is_binary(Map.get(connection, :oauth_access_token)) and connection.oauth_access_token != "" ->
        [
          {"authorization", "Bearer #{connection.oauth_access_token}"},
          {"content-type", "application/json"}
        ]

      is_binary(credentials["application_password"]) and is_binary(credentials["username"]) ->
        token = Base.encode64("#{credentials["username"]}:#{credentials["application_password"]}")

        [
          {"authorization", "Basic #{token}"},
          {"content-type", "application/json"}
        ]

      true ->
        raise "WordPress connection requires oauth_access_token or username/application_password"
    end
  end

  @spec normalize_base_url!(map()) :: String.t()
  defp normalize_base_url!(connection) do
    base_url = Map.get(connection, :base_url) || Map.get(connection, "base_url")

    if is_binary(base_url) and base_url != "" do
      String.trim_trailing(base_url, "/")
    else
      raise "WordPress connection requires base_url"
    end
  end

  @spec to_wordpress_status(String.t()) :: String.t()
  defp to_wordpress_status(status) do
    case status do
      "publish" -> "publish"
      "published" -> "publish"
      _ -> "draft"
    end
  end
end
