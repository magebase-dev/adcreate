defmodule AutopublishAiWeb.AuthController do
  @moduledoc "Authentication entry point — sign in, register, and OAuth."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Api.Service
  alias AutopublishAi.Auth.SessionManager
  alias AutopublishAiWeb.Locale
  alias AutopublishAiWeb.Auth.ForgotPasswordForm
  alias AutopublishAiWeb.Auth.ResetPasswordForm
  alias AutopublishAiWeb.Auth.ResendConfirmationForm
  alias AutopublishAiWeb.Auth.SignInForm
  alias AutopublishAiWeb.Auth.SignUpForm

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, params) do
    conn = put_auth_locale(conn, params)
    mode = Map.get(params, "mode", "sign_in")
    auth_form = if mode == "register", do: SignUpForm.form(params), else: SignInForm.form(params)

    confirmed_message =
      if Map.get(params, "confirmed") in ["1", "true"] do
        gettext("Your email has been confirmed. Sign in to continue.")
      end

    page_title =
      if confirmed_message,
        do: app_page_title(gettext("Email confirmed")),
        else: app_page_title(gettext("Sign in"))

    render_auth_page(conn, :show,
      mode: mode,
      page_title: page_title,
      page_description: gettext("Sign in or create your AutoPublish AI account."),
      message: confirmed_message,
      auth_form: auth_form
    )
  end

  @spec forgot_password(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def forgot_password(%Plug.Conn{method: "GET"} = conn, _params) do
    render_auth_page(conn, :forgot_password,
      page_title: app_page_title(gettext("Reset your password")),
      page_description: gettext("Request a password reset link for your AutoPublish AI account."),
      message: nil,
      submitted: false,
      submitted_email: nil,
      forgot_password_form: ForgotPasswordForm.form()
    )
  end

  def forgot_password(%Plug.Conn{method: "POST"} = conn, params) do
    case params do
      %{"forgot_password" => forgot_password_params} ->
        changeset = ForgotPasswordForm.changeset(%ForgotPasswordForm{}, forgot_password_params)

        if changeset.valid? do
          case Service.forgot_password(forgot_password_params) do
            {:ok, _result} ->
              render_auth_page(conn, :forgot_password,
                page_title: app_page_title(gettext("Check your email")),
                page_description: gettext("Check your email for the password reset link."),
                message: nil,
                submitted: true,
                submitted_email: Map.get(forgot_password_params, "email", ""),
                forgot_password_form: ForgotPasswordForm.form(forgot_password_params)
              )

            {:error, reason} ->
              raise "failed to request password reset: #{inspect(reason)}"
          end
        else
          conn
          |> put_status(:unprocessable_entity)
          |> render(:forgot_password,
            page_title: app_page_title(gettext("Reset your password")),
            page_description:
              gettext("Request a password reset link for your AutoPublish AI account."),
            message: nil,
            submitted: false,
            submitted_email: nil,
            forgot_password_form: ForgotPasswordForm.form(forgot_password_params, :validate)
          )
        end

      _other ->
        raise "forgot password requires nested forgot_password params"
    end
  end

  @spec reset_password(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def reset_password(%Plug.Conn{method: "GET"} = conn, params) do
    token = Map.get(params, "token", "")

    render_auth_page(conn, :reset_password,
      page_title: app_page_title(gettext("Choose a new password")),
      page_description: gettext("Finish resetting your AutoPublish AI password."),
      token: token,
      message: nil,
      error: nil,
      submitted: false,
      reset_password_form: ResetPasswordForm.form(%{"token" => token})
    )
  end

  def reset_password(%Plug.Conn{method: "POST"} = conn, params) do
    case params do
      %{"reset_password" => reset_password_params} ->
        changeset = ResetPasswordForm.changeset(%ResetPasswordForm{}, reset_password_params)

        if changeset.valid? do
          case reset_password_result(reset_password_params) do
            {:ok, _result} ->
              render_auth_page(conn, :reset_password,
                page_title: app_page_title(gettext("Choose a new password")),
                page_description: gettext("Finish resetting your AutoPublish AI password."),
                token: Map.get(reset_password_params, "token", ""),
                message: gettext("Your password has been updated. Sign in again to continue."),
                error: nil,
                submitted: true,
                reset_password_form: ResetPasswordForm.form(reset_password_params)
              )

            {:error, :invalid_or_expired_token} ->
              conn
              |> put_status(:unprocessable_entity)
              |> render(:reset_password,
                page_title: app_page_title(gettext("Choose a new password")),
                page_description: gettext("Finish resetting your AutoPublish AI password."),
                token: Map.get(reset_password_params, "token", ""),
                message: nil,
                error: gettext("That reset token is invalid or expired. Request a new one."),
                submitted: false,
                reset_password_form: ResetPasswordForm.form(reset_password_params)
              )

            {:error, reason} ->
              raise "failed to reset password: #{inspect(reason)}"
          end
        else
          conn
          |> put_status(:unprocessable_entity)
          |> render(:reset_password,
            page_title: app_page_title(gettext("Choose a new password")),
            page_description: gettext("Finish resetting your AutoPublish AI password."),
            token: Map.get(reset_password_params, "token", ""),
            message: nil,
            error: nil,
            submitted: false,
            reset_password_form: ResetPasswordForm.form(reset_password_params, :validate)
          )
        end

      _other ->
        raise "reset password requires nested reset_password params"
    end
  end

  @spec sign_in(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sign_in(conn, %{"sign_in" => sign_in_params}) do
    changeset = SignInForm.changeset(%SignInForm{}, sign_in_params)

    if changeset.valid? do
      case Service.sign_in(sign_in_params) do
        {:ok, %{user: user, workspace: workspace, redirect: redirect_to}} ->
          session = SessionManager.create_session!(user.id, workspace.id, session_metadata(conn))

          conn
          |> put_session(:authenticated, true)
          |> put_session(:session_token, session.token)
          |> put_session(:user_id, user.id)
          |> put_session(:workspace_id, workspace.id)
          |> configure_session(renew: true)
          |> redirect(to: redirect_to)

        {:error, :invalid_credentials} ->
          conn
          |> put_status(:unprocessable_entity)
          |> render_auth_page(:show,
            mode: "sign_in",
            page_title: app_page_title(gettext("Sign in")),
            page_description: gettext("Sign in or create your AutoPublish AI account."),
            error: gettext("Invalid email or password"),
            auth_form: SignInForm.form(sign_in_params)
          )

        {:error, :email_not_confirmed} ->
          conn
          |> put_status(:forbidden)
          |> render_auth_page(:show,
            mode: "sign_in",
            page_title: app_page_title(gettext("Confirm your email")),
            page_description: gettext("Confirm your email before signing in."),
            error: gettext("Please confirm your email address before signing in."),
            auth_form: SignInForm.form(sign_in_params),
            resend_confirmation_form:
              ResendConfirmationForm.form(%{"email" => sign_in_params["email"]})
          )

        {:error, reason} ->
          raise "failed to sign in: #{inspect(reason)}"
      end
    else
      conn
      |> put_status(:unprocessable_entity)
      |> render_auth_page(:show,
        mode: "sign_in",
        page_title: app_page_title(gettext("Sign in")),
        page_description: gettext("Sign in or create your AutoPublish AI account."),
        error: nil,
        auth_form: SignInForm.form(sign_in_params, :validate)
      )
    end
  end

  @spec sign_up(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sign_up(conn, %{"sign_up" => sign_up_params}) do
    changeset = SignUpForm.changeset(%SignUpForm{}, sign_up_params)

    if changeset.valid? do
      case Service.sign_up(sign_up_params) do
        {:ok, %{user: user}} ->
          render_auth_page(conn, :show,
            mode: "register",
            page_title: app_page_title(gettext("Check your email")),
            page_description:
              gettext("Confirm your email address to finish creating your account."),
            submitted: true,
            submitted_email: user.email,
            auth_form: SignUpForm.form(sign_up_params)
          )

        {:error, :invalid_or_expired_invite} ->
          conn
          |> put_status(:unprocessable_entity)
          |> render_auth_page(:show,
            mode: "register",
            page_title: app_page_title(gettext("Create your account")),
            page_description: gettext("Start publishing AI content in minutes."),
            error: gettext("That invite link is invalid or expired. Request a fresh invite."),
            auth_form: SignUpForm.form(sign_up_params)
          )

        {:error, :email_already_registered} ->
          conn
          |> put_status(:unprocessable_entity)
          |> render_auth_page(:show,
            mode: "register",
            page_title: app_page_title(gettext("Create your account")),
            page_description: gettext("Start publishing AI content in minutes."),
            error: gettext("That email is already registered. Sign in instead."),
            auth_form: SignUpForm.form(sign_up_params)
          )

        {:error, %Ecto.Changeset{}} ->
          conn
          |> put_status(:unprocessable_entity)
          |> render_auth_page(:show,
            mode: "register",
            page_title: app_page_title(gettext("Create your account")),
            page_description: gettext("Start publishing AI content in minutes."),
            error: gettext("That email is already registered. Sign in instead."),
            auth_form: SignUpForm.form(sign_up_params)
          )

        {:error, %Ash.Changeset{errors: errors}} when is_list(errors) ->
          if Enum.any?(errors, &duplicate_email_error?/1) do
            conn
            |> put_status(:unprocessable_entity)
            |> render_auth_page(:show,
              mode: "register",
              page_title: app_page_title(gettext("Create your account")),
              page_description: gettext("Start publishing AI content in minutes."),
              error: gettext("That email is already registered. Sign in instead."),
              auth_form: SignUpForm.form(sign_up_params)
            )
          else
            raise "failed to sign up: #{inspect(errors)}"
          end

        {:error, reason} ->
          raise "failed to sign up: #{inspect(reason)}"
      end
    else
      conn
      |> put_status(:unprocessable_entity)
      |> render_auth_page(:show,
        mode: "register",
        page_title: app_page_title(gettext("Create your account")),
        page_description: gettext("Start publishing AI content in minutes."),
        error: nil,
        auth_form: SignUpForm.form(sign_up_params, :validate)
      )
    end
  end

  @spec resend_confirmation(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def resend_confirmation(conn, %{"resend_confirmation" => resend_confirmation_params}) do
    changeset =
      ResendConfirmationForm.changeset(%ResendConfirmationForm{}, resend_confirmation_params)

    if changeset.valid? do
      case Service.resend_confirmation_email(resend_confirmation_params) do
        {:ok, %{success: true}} ->
          render_auth_page(conn, :show,
            mode: "sign_in",
            page_title: app_page_title(gettext("Check your email")),
            page_description: gettext("Confirm your email address to finish signing in."),
            submitted: true,
            submitted_email: Map.get(resend_confirmation_params, "email", ""),
            auth_form:
              SignInForm.form(%{"email" => Map.get(resend_confirmation_params, "email", "")})
          )

        {:error, :already_confirmed} ->
          conn
          |> put_status(:conflict)
          |> render_auth_page(:show,
            mode: "sign_in",
            page_title: app_page_title(gettext("Confirm your email")),
            page_description: gettext("Confirm your email before signing in."),
            error: gettext("That email address is already confirmed. Sign in instead."),
            auth_form:
              SignInForm.form(%{"email" => Map.get(resend_confirmation_params, "email", "")})
          )

        {:error, :email_not_found} ->
          conn
          |> put_status(:not_found)
          |> render_auth_page(:show,
            mode: "sign_in",
            page_title: app_page_title(gettext("Confirm your email")),
            page_description: gettext("Confirm your email before signing in."),
            error: gettext("We could not find an unconfirmed account for that email address."),
            auth_form:
              SignInForm.form(%{"email" => Map.get(resend_confirmation_params, "email", "")}),
            resend_confirmation_form: ResendConfirmationForm.form(resend_confirmation_params)
          )

        {:error, reason} ->
          raise "failed to resend confirmation email: #{inspect(reason)}"
      end
    else
      conn
      |> put_status(:unprocessable_entity)
      |> render_auth_page(:show,
        mode: "sign_in",
        page_title: app_page_title(gettext("Confirm your email")),
        page_description: gettext("Confirm your email before signing in."),
        error: nil,
        auth_form:
          SignInForm.form(%{"email" => Map.get(resend_confirmation_params, "email", "")}),
        resend_confirmation_form:
          ResendConfirmationForm.form(resend_confirmation_params, :validate)
      )
    end
  end

  @spec confirm_email(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def confirm_email(conn, params) do
    case Service.confirm_email(params) do
      {:ok, %{success: true}} ->
        redirect(conn, to: localize_path(~p"/auth?mode=sign_in&confirmed=1"))

      {:error, :invalid_or_expired_token} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_auth_page(:show,
          mode: "sign_in",
          page_title: app_page_title(gettext("Confirm your email")),
          page_description: gettext("Confirm your email before signing in."),
          error:
            gettext("That confirmation link is invalid or expired. Request a new sign-up email.")
        )

      {:error, reason} ->
        raise "failed to confirm email: #{inspect(reason)}"
    end
  end

  @spec accept_team_invite(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def accept_team_invite(conn, %{"token" => token}) do
    case Service.accept_team_invite(token) do
      {:ok, %{user: user, workspace: workspace}} ->
        session = SessionManager.create_session!(user.id, workspace.id, session_metadata(conn))

        conn
        |> put_session(:authenticated, true)
        |> put_session(:session_token, session.token)
        |> put_session(:user_id, user.id)
        |> put_session(:workspace_id, workspace.id)
        |> configure_session(renew: true)
        |> put_flash(
          :info,
          gettext("Invitation accepted. You are now part of %{workspace_name}.",
            workspace_name: workspace.name
          )
        )
        |> redirect(to: "/dashboard/team")

      {:error, {:invite_requires_signup, invite_email}} ->
        redirect(
          conn,
          to:
            localize_path(
              "/auth?mode=register&invite_token=#{URI.encode_www_form(token)}&email=#{URI.encode_www_form(invite_email)}"
            )
        )

      {:error, :invalid_or_expired_invite} ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_auth_page(:show,
          mode: "sign_in",
          page_title: app_page_title(gettext("Invite link expired")),
          page_description: gettext("Sign in or request a new invitation."),
          error: gettext("That invite link is invalid or expired. Request a new invite.")
        )

      {:error, reason} ->
        raise "failed to accept team invite: #{inspect(reason)}"
    end
  end

  @spec oauth_google(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def oauth_google(conn, params) do
    begin_oauth_redirect(conn, "google", params)
  end

  @spec oauth_callback(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def oauth_callback(conn, params) do
    conn = put_auth_locale(conn, params)

    case Service.complete_oauth_google(params) do
      {:ok, %{user: user, workspace: workspace, redirect: redirect_to}} ->
        session = SessionManager.create_session!(user.id, workspace.id, session_metadata(conn))

        conn
        |> put_session(:authenticated, true)
        |> put_session(:session_token, session.token)
        |> put_session(:user_id, user.id)
        |> put_session(:workspace_id, workspace.id)
        |> configure_session(renew: true)
        |> redirect(to: redirect_to)

      {:error, reason}
      when reason in [:missing_code, :missing_state, :invalid_or_expired_oauth_state] ->
        conn
        |> put_status(:unprocessable_entity)
        |> render_auth_page(:show,
          mode: "sign_in",
          page_title: app_page_title(gettext("Sign in")),
          page_description: gettext("Sign in with Google to continue."),
          error: gettext("Google sign-in failed. Try again."),
          auth_form: SignInForm.form(%{})
        )

      {:error, reason} ->
        raise "failed to complete google oauth: #{inspect(reason)}"
    end
  end

  @spec reset_password_result(map()) :: {:ok, map()} | {:error, term()}
  defp reset_password_result(params) do
    Service.reset_password(params)
  rescue
    Ecto.NoResultsError -> {:error, :invalid_or_expired_token}
  end

  @spec render_auth_page(Plug.Conn.t(), atom(), keyword()) :: Plug.Conn.t()
  defp render_auth_page(conn, template, assigns) do
    current_url = auth_current_url(conn)

    locale =
      Map.get(conn.assigns, :locale) ||
        Locale.resolve(nil, get_session(conn, :locale), get_req_header(conn, "accept-language"))

    Locale.put_locale(locale)

    meta =
      AutopublishAiWeb.SEO.build_meta(Map.new(assigns), %{
        title: Keyword.fetch!(assigns, :page_title),
        description: Keyword.fetch!(assigns, :page_description),
        current_url: current_url,
        robots: "noindex, nofollow",
        lang: locale
      })

    conn
    |> put_resp_header("cache-control", "no-store, no-cache, must-revalidate")
    |> put_resp_header("pragma", "no-cache")
    |> put_resp_header("expires", "0")
    |> put_layout(html: false)
    |> render(
      template,
      Keyword.merge(assigns, meta: meta, locale: locale, current_url: current_url)
    )
  end

  @spec put_auth_locale(Plug.Conn.t(), map()) :: Plug.Conn.t()
  defp put_auth_locale(conn, params) do
    locale =
      Locale.resolve(
        Map.get(params, "locale"),
        get_session(conn, :locale),
        get_req_header(conn, "accept-language")
      )

    Locale.put_locale(locale)

    conn
    |> put_session(:locale, locale)
    |> assign(:locale, locale)
  end

  @spec duplicate_email_error?(term()) :: boolean()
  defp duplicate_email_error?(%Ash.Error.Changes.InvalidAttribute{field: :email, message: message})
       when is_binary(message) do
    String.contains?(String.downcase(message), "already been taken")
  end

  defp duplicate_email_error?(_error), do: false

  @spec begin_oauth_redirect(Plug.Conn.t(), String.t(), map()) :: Plug.Conn.t()
  defp begin_oauth_redirect(conn, provider, params) do
    case Service.begin_oauth(provider, params) do
      {:ok, %{redirect_url: redirect_url}} ->
        redirect(conn, external: redirect_url)

      {:error, reason} ->
        raise "failed to begin oauth for #{provider}: #{inspect(reason)}"
    end
  end

  @spec session_metadata(Plug.Conn.t()) :: keyword()
  defp session_metadata(conn) do
    user_agent = get_req_header(conn, "user-agent") |> List.first()
    ip_address = conn.remote_ip |> :inet.ntoa() |> to_string()

    [user_agent: user_agent, ip_address: ip_address]
  end

  @spec app_page_title(String.t()) :: String.t()
  defp app_page_title(title), do: "#{title} · AutoPublish AI"

  @spec auth_current_url(Plug.Conn.t()) :: String.t()
  defp auth_current_url(conn) do
    path =
      case conn.query_string do
        "" -> conn.request_path
        query_string -> "#{conn.request_path}?#{query_string}"
      end

    AutopublishAiWeb.Endpoint.url()
    |> String.trim_trailing("/")
    |> Kernel.<>(path)
  end
end
