defmodule AutopublishAi.Integrations.Cms do
  @moduledoc "Dispatch layer for CMS provider integrations."

  alias AutopublishAi.Integrations.Cms.Managed
  alias AutopublishAi.Integrations.Cms.Ghost
  alias AutopublishAi.Integrations.Cms.Shopify
  alias AutopublishAi.Integrations.Cms.WordPress

  @spec test_connection!(String.t(), map()) :: map()
  def test_connection!(provider, connection) do
    if Mix.env() == :test do
      %{
        provider: provider,
        status: "connected",
        metadata: %{mode: "test", connection_id: Map.get(connection, :id)}
      }
    else
      do_test_connection!(provider, connection)
    end
  end

  @spec do_test_connection!(String.t(), map()) :: map()
  defp do_test_connection!(provider, connection) do
    case normalize_provider(provider) do
      :managed -> Managed.test_connection!(connection)
      :wordpress -> WordPress.test_connection!(connection)
      :shopify -> Shopify.test_connection!(connection)
      :ghost -> Ghost.test_connection!(connection)
      unknown -> raise "CMS provider #{inspect(unknown)} is not implemented"
    end
  end

  @spec publish_post!(String.t(), map(), map(), String.t()) :: map()
  def publish_post!(provider, connection, article, target_status) do
    if Mix.env() == :test do
      %{
        external_post_id: "test-#{normalize_provider(provider)}-#{article.id}",
        external_url: "https://example.test/#{normalize_provider(provider)}/#{article.slug}",
        provider_response: %{"mode" => "test", "target_status" => target_status}
      }
    else
      case normalize_provider(provider) do
        :managed -> Managed.publish_post!(connection, article, target_status)
        :wordpress -> WordPress.publish_post!(connection, article, target_status)
        :shopify -> Shopify.publish_post!(connection, article, target_status)
        :ghost -> Ghost.publish_post!(connection, article, target_status)
        unknown -> raise "CMS provider #{inspect(unknown)} is not implemented"
      end
    end
  end

  @spec normalize_provider(String.t() | atom()) :: atom()
  defp normalize_provider(provider) when is_atom(provider), do: provider

  defp normalize_provider(provider) when is_binary(provider) do
    case String.downcase(provider) do
      "managed" -> :managed
      "wordpress" -> :wordpress
      "shopify" -> :shopify
      "shopify-ai-app" -> :shopify
      "ghost" -> :ghost
      other -> raise "CMS provider #{other} is not supported"
    end
  end
end
