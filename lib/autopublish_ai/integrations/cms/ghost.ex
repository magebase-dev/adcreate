defmodule AutopublishAi.Integrations.Cms.Ghost do
  @moduledoc "Ghost Admin API adapter for integration testing and publishing."

  alias AutopublishAi.Integrations.HttpClient

  @api_version "v5.0"

  @spec test_connection!(map()) :: map()
  def test_connection!(connection) do
    base_url = normalize_base_url!(connection)

    response =
      HttpClient.request(:get, "#{base_url}/ghost/api/admin/site/",
        headers: auth_headers(connection)
      )
      |> HttpClient.require_success!("ghost_test_connection")

    %{
      provider: "ghost",
      status: "connected",
      metadata: response.body
    }
  end

  @spec publish_post!(map(), map(), String.t()) :: map()
  def publish_post!(connection, article, target_status) do
    base_url = normalize_base_url!(connection)

    payload = %{
      "posts" => [
        %{
          "title" => article.title,
          "slug" => article.slug,
          "html" => article.content_html || markdown_to_html(article.content_markdown || ""),
          "excerpt" => article.meta_description || "",
          "status" => to_ghost_status(target_status)
        }
      ]
    }

    response =
      HttpClient.request(:post, "#{base_url}/ghost/api/admin/posts/?source=html",
        headers: auth_headers(connection),
        json: payload,
        receive_timeout: 20_000
      )
      |> HttpClient.require_success!("ghost_publish_post")

    post =
      response.body
      |> Map.get("posts", [])
      |> List.first()
      |> Kernel.||(%{})

    %{
      external_post_id: post["id"],
      external_url: post["url"],
      provider_response: response.body
    }
  end

  @spec auth_headers(map()) :: [{String.t(), String.t()}]
  defp auth_headers(connection) do
    token = ghost_admin_jwt!(connection)

    [
      {"authorization", "Ghost #{token}"},
      {"accept-version", @api_version},
      {"content-type", "application/json"}
    ]
  end

  @spec ghost_admin_jwt!(map()) :: String.t()
  defp ghost_admin_jwt!(connection) do
    credentials = Map.get(connection, :encrypted_credentials) || %{}

    key = Map.get(credentials, "admin_api_key") || raise "Ghost connection requires admin_api_key"

    [key_id, secret_hex] = String.split(key, ":", parts: 2)

    issued_at = System.system_time(:second)

    header = %{"alg" => "HS256", "typ" => "JWT", "kid" => key_id}
    payload = %{"iat" => issued_at, "exp" => issued_at + 5 * 60, "aud" => "/admin/"}

    header_segment = encode_segment!(header)
    payload_segment = encode_segment!(payload)

    signing_input = "#{header_segment}.#{payload_segment}"
    secret = Base.decode16!(secret_hex, case: :mixed)

    signature =
      :crypto.mac(:hmac, :sha256, secret, signing_input)
      |> Base.url_encode64(padding: false)

    "#{signing_input}.#{signature}"
  end

  @spec encode_segment!(map()) :: String.t()
  defp encode_segment!(map) do
    map
    |> Jason.encode!()
    |> Base.url_encode64(padding: false)
  end

  @spec normalize_base_url!(map()) :: String.t()
  defp normalize_base_url!(connection) do
    base_url = Map.get(connection, :base_url) || Map.get(connection, "base_url")

    if is_binary(base_url) and base_url != "" do
      String.trim_trailing(base_url, "/")
    else
      raise "Ghost connection requires base_url"
    end
  end

  @spec markdown_to_html(String.t()) :: String.t()
  defp markdown_to_html(markdown) do
    markdown
    |> String.replace("\n", "<br/>")
  end

  @spec to_ghost_status(String.t()) :: String.t()
  defp to_ghost_status(status) do
    case status do
      "publish" -> "published"
      "published" -> "published"
      _ -> "draft"
    end
  end
end
