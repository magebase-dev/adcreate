defmodule AutopublishAi.Integrations.Cms.Managed do
  @moduledoc "Managed blog publisher for the platform-hosted site surface."

  @spec test_connection!(map()) :: map()
  def test_connection!(connection) do
    %{
      provider: "managed",
      status: "connected",
      metadata: %{mode: "managed", connection_id: Map.get(connection, :id)}
    }
  end

  @spec publish_post!(map(), map(), String.t()) :: map()
  def publish_post!(connection, article, target_status) do
    base_url =
      Map.get(connection, :base_url) || Map.get(connection, "base_url") ||
        raise("managed publish connection requires base_url")

    base_url = String.trim_trailing(base_url, "/")

    %{
      external_post_id: article.id,
      external_url: "#{base_url}/posts/#{article.slug}",
      provider_response: %{
        "mode" => "managed",
        "target_status" => target_status,
        "site_slug" => Map.get(connection, :site_slug) || Map.get(connection, "site_slug")
      }
    }
  end
end
