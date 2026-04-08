defmodule AutopublishAi.Integrations.LemonSqueezy do
  @moduledoc "LemonSqueezy billing integration for checkout sessions and webhook verification."

  alias AutopublishAi.Integrations.HttpClient

  @api_url "https://api.lemonsqueezy.com/v1"

  @spec create_checkout!(map()) :: map()
  def create_checkout!(%{
        workspace_id: workspace_id,
        email: email,
        name: name,
        plan: plan,
        interval: interval,
        success_url: success_url
      }) do
    if Mix.env() == :test do
      %{
        checkout_id: "test-checkout-#{workspace_id}",
        checkout_url: "https://checkout.test/lemonsqueezy/#{workspace_id}/#{plan}/#{interval}",
        test_mode: true
      }
    else
      do_create_checkout!(workspace_id, email, name, plan, interval, success_url)
    end
  end

  @spec do_create_checkout!(
          String.t(),
          String.t(),
          String.t(),
          String.t(),
          String.t(),
          String.t()
        ) :: map()
  defp do_create_checkout!(workspace_id, email, name, plan, interval, success_url) do
    variant_id = variant_id_for!(plan, interval)
    store_id = lemonsqueezy_store_id!()

    payload = %{
      "data" => %{
        "type" => "checkouts",
        "attributes" => %{
          "checkout_data" => %{
            "email" => email,
            "name" => name,
            "custom" => %{
              "workspace_id" => workspace_id,
              "plan" => plan,
              "interval" => interval
            }
          },
          "product_options" => %{
            "redirect_url" => success_url
          },
          "checkout_options" => %{
            "discount" => true,
            "subscription_preview" => true
          }
        },
        "relationships" => %{
          "store" => %{"data" => %{"type" => "stores", "id" => Integer.to_string(store_id)}},
          "variant" => %{"data" => %{"type" => "variants", "id" => Integer.to_string(variant_id)}}
        }
      }
    }

    response =
      HttpClient.request(:post, "#{@api_url}/checkouts",
        headers: lemonsqueezy_headers(),
        json: payload
      )
      |> HttpClient.require_success!("lemon_squeezy_create_checkout")

    attributes =
      get_in(response.body, ["data", "attributes"]) ||
        raise "invalid LemonSqueezy checkout response"

    %{
      checkout_id: get_in(response.body, ["data", "id"]),
      checkout_url: attributes["url"],
      test_mode: attributes["test_mode"]
    }
  end

  @spec customer_portal_url!(String.t()) :: String.t()
  def customer_portal_url!(customer_id) do
    if Mix.env() == :test do
      "https://billing.test/lemonsqueezy/#{customer_id}"
    else
      response =
        HttpClient.request(:get, "#{@api_url}/customers/#{customer_id}",
          headers: lemonsqueezy_headers()
        )
        |> HttpClient.require_success!("lemon_squeezy_get_customer")

      get_in(response.body, ["data", "attributes", "urls", "customer_portal"]) ||
        raise "missing LemonSqueezy customer portal URL"
    end
  end

  @spec verify_webhook_signature(binary(), String.t() | nil) :: :ok | {:error, atom()}
  def verify_webhook_signature(raw_body, signature_header) when is_binary(raw_body) do
    with secret when is_binary(secret) and secret != "" <-
           System.get_env("LEMONSQUEEZY_WEBHOOK_SECRET"),
         signature when is_binary(signature) and signature != "" <- signature_header do
      expected =
        :crypto.mac(:hmac, :sha256, secret, raw_body)
        |> Base.encode16(case: :lower)

      if Plug.Crypto.secure_compare(expected, String.downcase(signature)) do
        :ok
      else
        {:error, :invalid_webhook_signature}
      end
    else
      nil -> {:error, :webhook_secret_missing}
      "" -> {:error, :webhook_signature_missing}
      _ -> {:error, :webhook_signature_missing}
    end
  end

  @spec lemonsqueezy_headers() :: [{String.t(), String.t()}]
  defp lemonsqueezy_headers do
    [
      {"accept", "application/vnd.api+json"},
      {"content-type", "application/vnd.api+json"},
      {"authorization", "Bearer #{lemonsqueezy_api_key!()}"}
    ]
  end

  @spec variant_id_for!(String.t(), String.t()) :: integer()
  defp variant_id_for!(plan, interval) do
    variants = Application.get_env(:autopublish_ai, :lemonsqueezy_variants) || %{}
    key = "#{plan}:#{interval}"

    case Map.get(variants, key) do
      id when is_integer(id) -> id
      _ -> raise "missing LemonSqueezy variant mapping for #{key}"
    end
  end

  @spec lemonsqueezy_api_key!() :: String.t()
  defp lemonsqueezy_api_key! do
    System.get_env("LEMONSQUEEZY_API_KEY") || raise "LEMONSQUEEZY_API_KEY is required"
  end

  @spec lemonsqueezy_store_id!() :: integer()
  defp lemonsqueezy_store_id! do
    value = System.get_env("LEMONSQUEEZY_STORE_ID") || raise "LEMONSQUEEZY_STORE_ID is required"

    case Integer.parse(value) do
      {id, ""} -> id
      _ -> raise "LEMONSQUEEZY_STORE_ID must be an integer"
    end
  end
end
