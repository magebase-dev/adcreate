defmodule AutopublishAiWeb.AuthControllerTest do
  use AutopublishAiWeb.ConnCase, async: false

  alias AutopublishAi.Api.Models.User
  alias AutopublishAi.Api.Models.TeamInvite
  alias AutopublishAi.Api.Models.Workspace
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Api.Service
  alias AutopublishAi.Api.Models.OAuthState
  alias AutopublishAi.Repo
  alias Swoosh.Adapters.Local.Storage.Memory

  @spec unique_email() :: String.t()
  defp unique_email do
    "user-#{System.unique_integer([:positive])}@example.com"
  end

  @spec create_member_user() :: %{email: String.t(), password: String.t()}
  defp create_member_user do
    password = "Password123!"

    {:ok, %{user: user, confirmation_token: confirmation_token}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Workspace Member"
      })

    {:ok, %{success: true}} = Service.confirm_email(%{"token" => confirmation_token})

    %{email: user.email, password: password}
  end

  @spec create_invited_workspace(String.t()) :: %{workspace: Workspace.t(), inviter: User.t()}
  defp create_invited_workspace(suffix) do
    inviter =
      %User{}
      |> User.create_changeset(%{
        email: "inviter-#{suffix}@example.com",
        name: "Inviter #{suffix}",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    workspace =
      %Workspace{}
      |> Workspace.create_changeset(%{
        name: "Invite Workspace #{suffix}",
        slug: "invite-workspace-#{suffix}",
        tenant: "invite-workspace-#{suffix}",
        owner_user_id: inviter.id,
        plan_key: "pro",
        billing_interval: "monthly"
      })
      |> Repo.insert!()

    %{workspace: workspace, inviter: inviter}
  end

  @spec stub_google_oauth(String.t()) :: atom()
  defp stub_google_oauth(email) do
    stub_name = __MODULE__.GoogleOAuthStub

    Req.Test.stub(stub_name, fn conn ->
      case {conn.method, conn.request_path} do
        {"POST", "/token"} ->
          Req.Test.json(conn, %{
            "access_token" => "test-google-access-token",
            "expires_in" => 3600,
            "scope" => "openid email profile",
            "token_type" => "Bearer"
          })

        {"GET", "/v1/userinfo"} ->
          Req.Test.json(conn, %{
            "sub" => "google-user-123",
            "email" => email,
            "name" => "Google Sign-In User",
            "picture" => "https://example.com/avatar.png"
          })

        other ->
          raise "unexpected Google OAuth request: #{inspect(other)}"
      end
    end)

    Req.default_options(plug: {Req.Test, stub_name})

    stub_name
  end

  setup do
    original_req_defaults = Req.default_options()

    env = [
      {"GOOGLE_OAUTH_CLIENT_ID", System.get_env("GOOGLE_OAUTH_CLIENT_ID")},
      {"GOOGLE_OAUTH_CLIENT_SECRET", System.get_env("GOOGLE_OAUTH_CLIENT_SECRET")},
      {"APP_PUBLIC_URL", System.get_env("APP_PUBLIC_URL")}
    ]

    System.put_env("GOOGLE_OAUTH_CLIENT_ID", "test-google-client-id")
    System.put_env("GOOGLE_OAUTH_CLIENT_SECRET", "test-google-client-secret")
    System.put_env("APP_PUBLIC_URL", "https://app.example.test")
    Memory.delete_all()

    on_exit(fn ->
      Enum.each(env, fn
        {key, nil} -> System.delete_env(key)
        {key, value} -> System.put_env(key, value)
      end)

      Req.default_options(original_req_defaults)
      Memory.delete_all()
    end)

    :ok
  end

  test "POST /auth/sign-in signs in a workspace member and reaches the dashboard", %{conn: conn} do
    %{email: email, password: password} = create_member_user()

    conn = post(conn, "/auth/sign-in", %{"sign_in" => %{email: email, password: password}})
    assert redirected_to(conn) == "/dashboard"

    html = conn |> recycle() |> get("/dashboard") |> html_response(200)
    assert html =~ "Dashboard"

    api_conn = conn |> recycle() |> get("/api/workspaces/current")
    assert %{"workspace" => %{"name" => _}} = json_response(api_conn, 200)
  end

  test "POST /auth/sign-up asks the user to confirm their email before continuing", %{conn: conn} do
    email = unique_email()

    html =
      conn
      |> post("/auth/sign-up", %{
        "sign_up" => %{
          name: "Browser Signup User",
          email: email,
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      })
      |> html_response(200)

    assert html =~ "Check your email"
    assert html =~ email
  end

  test "GET /auth persists a requested locale in the session and renders translated copy", %{
    conn: conn
  } do
    conn = get(conn, "/auth?locale=es")
    html = html_response(conn, 200)

    assert html =~ ~s(<html lang="es")
    assert html =~ "Bienvenido de nuevo"
    assert html =~ "Continuar con Google"
    refute html =~ "GitHub"
    assert get_session(conn, :locale) == "es"

    persisted_html = conn |> recycle() |> get("/auth") |> html_response(200)

    assert persisted_html =~ ~s(<html lang="es")
    assert persisted_html =~ "Bienvenido de nuevo"
  end

  test "GET /auth?mode=register renders password confirmation and spaced actions", %{conn: conn} do
    html = conn |> get("/auth?mode=register") |> html_response(200)

    assert html =~ ~s(id="auth-password")
    assert html =~ "Confirm password"
    assert html =~ ~s(name="sign_up[password_confirmation]")
    assert html =~ ~s(class="auth-form-actions")
  end

  test "POST /auth/sign-in blocks unconfirmed email/password accounts", %{conn: conn} do
    password = "Password123!"

    {:ok, %{user: user}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Pending User"
      })

    conn = post(conn, "/auth/sign-in", %{"sign_in" => %{email: user.email, password: password}})

    assert conn.status == 403
    html = html_response(conn, 403)

    assert html =~ "Please confirm your email address before signing in."
    assert html =~ "Resend confirmation email"
    assert html =~ ~s(action="/auth/resend-confirmation")
  end

  test "POST /auth/resend-confirmation sends a fresh confirmation email for an unconfirmed account",
       %{
         conn: conn
       } do
    password = "Password123!"

    {:ok, %{user: user}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Pending User"
      })

    Memory.delete_all()

    conn =
      post(conn, "/auth/resend-confirmation", %{
        "resend_confirmation" => %{"email" => user.email}
      })

    html = html_response(conn, 200)
    emails = Memory.all()

    assert html =~ "Check your email"
    assert html =~ user.email
    assert length(emails) == 1

    [email] = emails
    assert email.subject == "Confirm your AutoPublish AI account"
    assert email.to == [{"", user.email}]
  end

  test "POST /auth/resend-confirmation rejects already confirmed accounts", %{conn: conn} do
    password = "Password123!"

    {:ok, %{user: user, confirmation_token: confirmation_token}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Confirmed User"
      })

    {:ok, %{success: true}} = Service.confirm_email(%{"token" => confirmation_token})
    Memory.delete_all()

    conn =
      post(conn, "/auth/resend-confirmation", %{
        "resend_confirmation" => %{"email" => user.email}
      })

    assert conn.status == 409
    assert html_response(conn, 409) =~ "That email address is already confirmed. Sign in instead."
    assert Memory.all() == []
  end

  test "POST /auth/sign-in shows a flash message for invalid credentials", %{conn: conn} do
    conn =
      post(conn, "/auth/sign-in", %{"sign_in" => %{email: "missing@example.com", password: "bad"}})

    assert conn.status == 422
    assert html_response(conn, 422) =~ "Invalid email or password"
  end

  test "GET /auth/confirm-email confirms the account and unlocks sign in", %{conn: conn} do
    password = "Password123!"

    {:ok, %{confirmation_token: confirmation_token, user: user}} =
      Service.sign_up(%{
        "email" => unique_email(),
        "password" => password,
        "name" => "Confirm User"
      })

    conn = get(conn, "/auth/confirm-email?token=#{confirmation_token}")

    assert redirected_to(conn) == "/auth?mode=sign_in&confirmed=1"

    html = conn |> recycle() |> get("/auth?mode=sign_in&confirmed=1") |> html_response(200)
    assert html =~ "Your email has been confirmed. Sign in to continue."

    confirmed_user = Repo.get!(User, user.id)
    assert confirmed_user.email_verified_at
  end

  test "GET /auth/team-invites/:token accepts an invite for an existing user", %{conn: conn} do
    suffix = Integer.to_string(System.unique_integer([:positive]))

    invited_user =
      %User{}
      |> User.create_changeset(%{
        email: "invited-#{suffix}@example.com",
        name: "Invited User",
        password_hash: "hashed-password"
      })
      |> Repo.insert!()

    %{workspace: workspace, inviter: inviter} = create_invited_workspace(suffix)

    Memory.delete_all()

    {:ok, %{invite: invite, token: token}} =
      Service.create_team_invite(%{
        workspace_id: workspace.id,
        invited_by_user_id: inviter.id,
        email: invited_user.email,
        role: "editor"
      })

    assert invite.email == invited_user.email

    [email] = Memory.all()
    assert email.subject == "You are invited to join AutoPublish AI"
    assert email.to == [{"", invited_user.email}]
    assert email.html_body =~ "Accept Invitation"
    assert email.html_body =~ "/auth/team-invites/#{token}"

    conn = get(conn, "/auth/team-invites/#{token}")

    assert redirected_to(conn) == "/dashboard/team"
    conn = fetch_flash(conn)
    assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Invitation accepted"
    assert is_binary(get_session(conn, :session_token))

    membership =
      Repo.get_by(WorkspaceMembership,
        workspace_id: workspace.id,
        user_id: invited_user.id,
        role: "editor"
      )

    assert membership
    assert Repo.get_by(TeamInvite, id: invite.id).accepted_at
  end

  test "GET /auth/team-invites/:token redirects missing users to sign up with the invite token",
       %{
         conn: conn
       } do
    suffix = Integer.to_string(System.unique_integer([:positive]))
    missing_email = "invitee-#{suffix}@example.com"
    %{workspace: workspace, inviter: inviter} = create_invited_workspace(suffix)

    {:ok, %{token: token}} =
      Service.create_team_invite(%{
        workspace_id: workspace.id,
        invited_by_user_id: inviter.id,
        email: missing_email,
        role: "member"
      })

    conn = get(conn, "/auth/team-invites/#{token}")

    assert redirected_to(conn) ==
             "/auth?mode=register&invite_token=#{URI.encode_www_form(token)}&email=#{URI.encode_www_form(missing_email)}"
  end

  test "POST /auth/sign-up renders a duplicate email error instead of crashing", %{conn: conn} do
    email = unique_email()

    _conn =
      post(conn, "/auth/sign-up", %{
        "sign_up" => %{
          name: "Browser Signup User",
          email: email,
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      })

    conn =
      post(conn, "/auth/sign-up", %{
        "sign_up" => %{
          name: "Browser Signup User Two",
          email: email,
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      })

    assert conn.status == 422
    assert html_response(conn, 422) =~ "That email is already registered. Sign in instead."
  end

  test "POST /auth/oauth/google redirects to the Google authorization URL", %{conn: conn} do
    conn = post(conn, "/auth/oauth/google", %{})

    assert conn.status == 302

    assert get_resp_header(conn, "location") |> List.first() =~
             "https://accounts.google.com/o/oauth2/v2/auth"

    assert Repo.get_by(OAuthState,
             provider: "google",
             redirect_uri: "https://app.example.test/auth/oauth/google/callback"
           )
  end

  test "GET /auth/oauth/google/callback signs in with Google and creates a session", %{conn: conn} do
    email = unique_email()
    _stub_name = stub_google_oauth(email)

    conn = post(conn, "/auth/oauth/google", %{})

    %OAuthState{state: state, redirect_uri: redirect_uri, status: "created"} =
      Repo.get_by!(OAuthState, provider: "google")

    assert redirect_uri == "https://app.example.test/auth/oauth/google/callback"

    conn = get(conn, "/auth/oauth/google/callback?code=test-code&state=#{state}")

    assert redirected_to(conn) == "/dashboard"
    assert get_session(conn, :authenticated) == true
    assert is_binary(get_session(conn, :session_token))

    user = Repo.get_by!(User, email: email)
    assert user.name == "Google Sign-In User"
    assert user.avatar_url == "https://example.com/avatar.png"
    assert user.email_verified_at
    assert user.last_login_at

    workspace = Repo.get_by!(Workspace, owner_user_id: user.id)
    assert workspace.name == "Google Sign-In User Workspace"

    membership = Repo.get_by!(WorkspaceMembership, workspace_id: workspace.id, user_id: user.id)
    assert membership.role == "owner"

    oauth_state = Repo.get_by!(OAuthState, provider: "google", state: state)
    assert oauth_state.status == "completed"
    assert oauth_state.user_id == user.id
    assert oauth_state.workspace_id == workspace.id
  end

  test "GET /auth/forgot-password renders the reset form", %{conn: conn} do
    html = conn |> get("/auth/forgot-password") |> html_response(200)

    assert html =~ "Reset your password"
    assert html =~ "Send reset link"
  end

  test "POST /auth/forgot-password renders the confirmation state", %{conn: conn} do
    html =
      conn
      |> post("/auth/forgot-password", %{"forgot_password" => %{email: "missing@example.com"}})
      |> html_response(200)

    assert html =~ "We've sent a link to your email address. Click it to continue."
  end

  test "GET /auth/reset-password renders the reset form", %{conn: conn} do
    html = conn |> get("/auth/reset-password?token=test-token") |> html_response(200)

    assert html =~ "Set new password"
    assert html =~ ~s(name="reset_password[token]" value="test-token")
  end

  test "POST /auth/reset-password returns an explicit invalid token response", %{conn: conn} do
    conn =
      post(conn, "/auth/reset-password", %{
        "reset_password" => %{
          token: "invalid-token",
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      })

    assert conn.status == 422
    assert response(conn, 422) =~ "That reset token is invalid or expired."
  end
end
