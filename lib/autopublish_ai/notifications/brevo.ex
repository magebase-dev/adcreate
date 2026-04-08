defmodule AutopublishAi.Notifications.Brevo do
  @moduledoc "Brevo transactional email sender."

  alias AutopublishAi.Integrations.HttpClient

  @api_url "https://api.brevo.com/v3/smtp/email"

  @spec send_template_email!(map()) :: map()
  def send_template_email!(%{
        to_email: to_email,
        to_name: to_name,
        template_id: template_id,
        params: params,
        tags: tags
      }) do
    payload = %{
      "sender" => %{
        "name" => sender_name!(),
        "email" => sender_email!()
      },
      "to" => [%{"email" => to_email, "name" => to_name}],
      "templateId" => template_id,
      "params" => params,
      "tags" => tags
    }

    response =
      HttpClient.request(:post, @api_url,
        headers: [
          {"api-key", brevo_api_key!()},
          {"accept", "application/json"},
          {"content-type", "application/json"}
        ],
        json: payload
      )
      |> HttpClient.require_success!("brevo_send_template_email")

    %{
      provider: "brevo",
      provider_message_id: response.body["messageId"],
      response: response.body
    }
  end

  @spec send_html_email!(map()) :: map()
  def send_html_email!(%{
        to_email: to_email,
        to_name: to_name,
        subject: subject,
        html_content: html_content,
        tags: tags
      }) do
    payload = %{
      "sender" => %{
        "name" => sender_name!(),
        "email" => sender_email!()
      },
      "to" => [%{"email" => to_email, "name" => to_name}],
      "subject" => subject,
      "htmlContent" => html_content,
      "tags" => tags
    }

    response =
      HttpClient.request(:post, @api_url,
        headers: [
          {"api-key", brevo_api_key!()},
          {"accept", "application/json"},
          {"content-type", "application/json"}
        ],
        json: payload
      )
      |> HttpClient.require_success!("brevo_send_html_email")

    %{
      provider: "brevo",
      provider_message_id: response.body["messageId"],
      response: response.body
    }
  end

  @spec brevo_api_key!() :: String.t()
  defp brevo_api_key! do
    System.get_env("BREVO_API_KEY") || raise "BREVO_API_KEY is required"
  end

  @spec sender_email!() :: String.t()
  defp sender_email! do
    System.get_env("BREVO_SENDER_EMAIL") || raise "BREVO_SENDER_EMAIL is required"
  end

  @spec sender_name!() :: String.t()
  defp sender_name! do
    System.get_env("BREVO_SENDER_NAME") || "AutoPublish AI"
  end
end
