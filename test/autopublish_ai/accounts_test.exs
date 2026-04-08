defmodule AutopublishAi.AccountsTest do
  use AutopublishAi.DataCase, async: false

  alias AutopublishAi.Accounts
  alias AutopublishAi.Api.Models.User
  alias AshAuthentication.Info
  alias AshAuthentication.Strategy

  @spec unique_email() :: String.t()
  defp unique_email do
    "ash-user-#{System.unique_integer([:positive])}@example.com"
  end

  setup do
    original_env = [
      {"GOOGLE_OAUTH_CLIENT_ID", System.get_env("GOOGLE_OAUTH_CLIENT_ID")},
      {"GOOGLE_OAUTH_CLIENT_SECRET", System.get_env("GOOGLE_OAUTH_CLIENT_SECRET")},
      {"APP_PUBLIC_URL", System.get_env("APP_PUBLIC_URL")}
    ]

    System.put_env("GOOGLE_OAUTH_CLIENT_ID", "test-google-client-id")
    System.put_env("GOOGLE_OAUTH_CLIENT_SECRET", "test-google-client-secret")
    System.put_env("APP_PUBLIC_URL", "https://app.example.test")

    on_exit(fn ->
      Enum.each(original_env, fn
        {key, nil} -> System.delete_env(key)
        {key, value} -> System.put_env(key, value)
      end)
    end)

    :ok
  end

  describe "password authentication" do
    test "register_with_password stores a hashed password and accepted profile fields" do
      email = unique_email()

      assert {:ok, user} =
               Accounts.register_with_password(
                 email,
                 "Password123!",
                 "Password123!",
                 "Ash Auth User"
               )

      assert to_string(user.email) == email
      assert user.name == "Ash Auth User"
      refute user.password_hash == "Password123!"
      assert String.length(user.password_hash) > 20
    end

    test "register_with_password can return Ash notifications explicitly" do
      email = unique_email()

      assert {:ok, user, notifications} =
               Accounts.register_with_password(
                 email,
                 "Password123!",
                 "Password123!",
                 "Notification User",
                 return_notifications?: true
               )

      assert user.id
      assert is_list(notifications)
    end

    test "sign_in_with_password authenticates a confirmed user" do
      email = unique_email()

      assert {:ok, registered_user} =
               Accounts.register_with_password(
                 email,
                 "Password123!",
                 "Password123!",
                 "Confirmed User"
               )

      User
      |> Repo.get!(registered_user.id)
      |> User.update_changeset(%{
        email_verified_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
      |> Repo.update!()

      assert {:ok, authenticated_user} =
               Accounts.sign_in_with_password(email, "Password123!")

      assert authenticated_user.id == registered_user.id
    end

    test "sign_in_with_password rejects an invalid password" do
      email = unique_email()

      assert {:ok, registered_user} =
               Accounts.register_with_password(
                 email,
                 "Password123!",
                 "Password123!",
                 "Confirmed User"
               )

      User
      |> Repo.get!(registered_user.id)
      |> User.update_changeset(%{
        email_verified_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
      |> Repo.update!()

      assert {:error, _reason} = Accounts.sign_in_with_password(email, "WrongPassword123!")
    end
  end

  describe "google authentication" do
    test "google strategy builds the OAuth request redirect" do
      strategy = Info.strategy!(AutopublishAi.Accounts.User, :google)

      assert Strategy.routes(strategy) == [
               {"/oauth/google", :request},
               {"/oauth/google/callback", :callback}
             ]

      conn =
        Phoenix.ConnTest.build_conn()
        |> Plug.Test.init_test_session(%{})

      conn = Strategy.plug(strategy, :request, conn)
      [location] = Plug.Conn.get_resp_header(conn, "location")
      uri = URI.parse(location)
      query_params = URI.decode_query(uri.query || "")

      assert conn.status == 302
      assert uri.host == "accounts.google.com"
      assert uri.path == "/o/oauth2/v2/auth"
      assert query_params["client_id"] == "test-google-client-id"
      assert query_params["redirect_uri"] == "https://app.example.test/auth/oauth/google/callback"

      assert query_params["scope"] ==
               "https://www.googleapis.com/auth/userinfo.email https://www.googleapis.com/auth/userinfo.profile"
    end

    test "register_with_google stores and upserts a verified profile" do
      email = unique_email()

      assert {:ok, user} =
               Accounts.register_with_google(
                 %{
                   "email" => String.upcase(email),
                   "name" => "Google Sign-In User",
                   "picture" => "https://example.com/avatar.png"
                 },
                 %{"access_token" => "test-google-access-token"},
                 %{},
                 []
               )

      assert to_string(user.email) == email
      assert user.name == "Google Sign-In User"
      assert user.avatar_url == "https://example.com/avatar.png"
      assert is_nil(user.password_hash)
      assert user.email_verified_at
      assert user.last_login_at

      assert {:ok, updated_user} =
               Accounts.register_with_google(
                 %{
                   "email" => email,
                   "given_name" => "Google Sign-In User Updated",
                   "avatar_url" => "https://example.com/new-avatar.png"
                 },
                 %{"access_token" => "test-google-access-token"},
                 %{},
                 []
               )

      assert updated_user.id == user.id
      assert updated_user.email == user.email
      assert updated_user.name == "Google Sign-In User Updated"
      assert updated_user.avatar_url == "https://example.com/new-avatar.png"
    end

    test "register_with_google fails loudly when email is missing" do
      error =
        assert_raise Ash.Error.Unknown, fn ->
          Accounts.register_with_google(%{"name" => "Google User"}, %{}, %{}, [])
        end

      assert Exception.message(error) =~ "google oauth user info is missing an email"
    end

    test "register_with_google fails loudly when display name is missing" do
      error =
        assert_raise Ash.Error.Unknown, fn ->
          Accounts.register_with_google(%{"email" => unique_email()}, %{}, %{}, [])
        end

      assert Exception.message(error) =~ "google oauth user info is missing a display name"
    end
  end
end
