defmodule AutopublishAi.Integrations.WebhookVerifier do
  @moduledoc "Signature verification for incoming provider webhooks."

  alias AutopublishAi.Integrations.LemonSqueezy

  @spec verify(String.t(), binary(), String.t() | nil) :: :ok | {:error, atom()}
  def verify("lemon_squeezy", raw_body, signature) do
    LemonSqueezy.verify_webhook_signature(raw_body, signature)
  end

  def verify("shopify", raw_body, signature) do
    with secret when is_binary(secret) and secret != "" <-
           System.get_env("SHOPIFY_WEBHOOK_SECRET"),
         header when is_binary(header) and header != "" <- signature do
      expected =
        :crypto.mac(:hmac, :sha256, secret, raw_body)
        |> Base.encode64()

      if Plug.Crypto.secure_compare(expected, header) do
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

  def verify(_provider, _raw_body, _signature), do: {:error, :unsupported_webhook_provider}
end
