defmodule AutopublishAi.Integrations.OAuth.Google do
  @moduledoc "Google OAuth2 integration for auth sign-in/up flows."

  alias AutopublishAi.Integrations.HttpClient

  @authorize_url "https://accounts.google.com/o/oauth2/v2/auth"
  @token_url "https://oauth2.googleapis.com/token"
  @userinfo_url "https://openidconnect.googleapis.com/v1/userinfo"

  @default_scopes [
    "openid",
    "email",
    "profile"
  ]

  @spec authorization_url(String.t(), String.t()) :: String.t()
  def authorization_url(state, redirect_uri) do
    %{
      client_id: google_client_id!(),
      redirect_uri: redirect_uri,
      response_type: "code",
      access_type: "offline",
      include_granted_scopes: "true",
      prompt: "consent",
      scope: Enum.join(@default_scopes, " "),
      state: state
    }
    |> URI.encode_query()
    |> then(&"#{@authorize_url}?#{&1}")
  end

  @spec exchange_code!(String.t(), String.t()) :: map()
  def exchange_code!(code, redirect_uri) do
    response =
      HttpClient.request(:post, @token_url,
        headers: [{"content-type", "application/x-www-form-urlencoded"}],
        body:
          URI.encode_query(%{
            code: code,
            client_id: google_client_id!(),
            client_secret: google_client_secret!(),
            redirect_uri: redirect_uri,
            grant_type: "authorization_code"
          })
      )
      |> HttpClient.require_success!("google_oauth_exchange_code")

    case response.body do
      %{"access_token" => access_token} = token_response
      when is_binary(access_token) and access_token != "" ->
        token_response

      _ ->
        raise "google_oauth_exchange_code response missing access_token"
    end
  end

  @spec fetch_user!(String.t()) :: map()
  def fetch_user!(access_token) do
    response =
      HttpClient.request(:get, @userinfo_url,
        headers: [{"authorization", "Bearer #{access_token}"}]
      )
      |> HttpClient.require_success!("google_oauth_fetch_user")

    email = response.body["email"] || raise "google_oauth_fetch_user response missing email"

    name =
      response.body["name"] || response.body["given_name"] ||
        raise("google_oauth_fetch_user response missing name")

    %{
      provider_user_id:
        response.body["sub"] || raise("google_oauth_fetch_user response missing sub"),
      email: email,
      name: name,
      avatar_url: response.body["picture"]
    }
  end

  @spec google_client_id!() :: String.t()
  defp google_client_id! do
    System.get_env("GOOGLE_OAUTH_CLIENT_ID") || raise "GOOGLE_OAUTH_CLIENT_ID is required"
  end

  @spec google_client_secret!() :: String.t()
  defp google_client_secret! do
    System.get_env("GOOGLE_OAUTH_CLIENT_SECRET") || raise "GOOGLE_OAUTH_CLIENT_SECRET is required"
  end
end
