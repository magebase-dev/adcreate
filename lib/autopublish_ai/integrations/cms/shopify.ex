defmodule AutopublishAi.Integrations.Cms.Shopify do
  @moduledoc "Shopify Admin API adapter for integration testing and blog publishing."

  alias AutopublishAi.Integrations.HttpClient

  @api_version "2024-10"

  @spec test_connection!(map()) :: map()
  def test_connection!(connection) do
    base_url = normalize_base_url!(connection)

    response =
      HttpClient.request(:get, "#{base_url}/admin/api/#{@api_version}/shop.json",
        headers: auth_headers(connection)
      )
      |> HttpClient.require_success!("shopify_test_connection")

    %{
      provider: "shopify",
      status: "connected",
      metadata: response.body["shop"] || %{}
    }
  end

  @spec publish_post!(map(), map(), String.t()) :: map()
  def publish_post!(connection, article, target_status) do
    base_url = normalize_base_url!(connection)
    blog_id = blog_id!(connection)

    payload = %{
      "article" => %{
        "title" => article.title,
        "body_html" => article.content_html || markdown_to_html(article.content_markdown || ""),
        "summary_html" => article.meta_description || "",
        "published" => target_status in ["publish", "published"]
      }
    }

    response =
      HttpClient.request(
        :post,
        "#{base_url}/admin/api/#{@api_version}/blogs/#{blog_id}/articles.json",
        headers: auth_headers(connection),
        json: payload,
        receive_timeout: 20_000
      )
      |> HttpClient.require_success!("shopify_publish_post")

    article_payload = response.body["article"] || %{}

    %{
      external_post_id: Integer.to_string(article_payload["id"] || 0),
      external_url:
        article_payload["handle"] && "#{base_url}/blogs/news/#{article_payload["handle"]}",
      provider_response: response.body
    }
  end

  @spec auth_headers(map()) :: [{String.t(), String.t()}]
  defp auth_headers(connection) do
    credentials = Map.get(connection, :encrypted_credentials) || %{}
    token = Map.get(credentials, "access_token") || Map.get(connection, :oauth_access_token)

    if is_binary(token) and token != "" do
      [
        {"x-shopify-access-token", token},
        {"content-type", "application/json"}
      ]
    else
      raise "Shopify connection requires access token"
    end
  end

  @spec blog_id!(map()) :: String.t()
  defp blog_id!(connection) do
    credentials = Map.get(connection, :encrypted_credentials) || %{}

    case Map.get(credentials, "blog_id") do
      value when is_binary(value) and value != "" -> value
      value when is_integer(value) -> Integer.to_string(value)
      _ -> raise "Shopify connection requires blog_id in credentials"
    end
  end

  @spec normalize_base_url!(map()) :: String.t()
  defp normalize_base_url!(connection) do
    base_url = Map.get(connection, :base_url) || Map.get(connection, "base_url")

    if is_binary(base_url) and base_url != "" do
      String.trim_trailing(base_url, "/")
    else
      raise "Shopify connection requires base_url"
    end
  end

  @spec markdown_to_html(String.t()) :: String.t()
  defp markdown_to_html(markdown) do
    markdown
    |> String.replace("\n", "<br/>")
  end
end
