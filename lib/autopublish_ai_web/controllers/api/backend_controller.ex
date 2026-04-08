defmodule AutopublishAiWeb.Api.BackendController do
  @moduledoc "Primary JSON API controller implementing the product route contract."

  use AutopublishAiWeb, :controller

  alias AutopublishAi.Api.Service
  alias AutopublishAi.Auth.SessionManager

  @authenticated_actions [
    :workspaces_current,
    :sites_create,
    :sites_index,
    :sites_show,
    :integrations_connect,
    :integrations_test,
    :integrations_update,
    :keywords_research,
    :briefs_create,
    :briefs_show,
    :site_inspector_run,
    :articles_create,
    :articles_index,
    :articles_show,
    :articles_update,
    :articles_generate_outline,
    :articles_generate_draft,
    :articles_regenerate_section,
    :articles_seo_pass,
    :articles_export,
    :youtube_import,
    :images_generate,
    :schedules_create,
    :schedules_index,
    :schedules_update,
    :schedules_pause,
    :articles_publish,
    :gsc_connect,
    :gsc_sync,
    :analytics_summary,
    :visibility_projects_create,
    :visibility_projects_scan,
    :visibility_projects_results,
    :tools_run,
    :billing_usage,
    :billing_checkout,
    :billing_portal
  ]

  plug :load_auth_context when action in @authenticated_actions

  @spec sign_in(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sign_in(conn, params) do
    case Service.sign_in(params) do
      {:ok, result} ->
        session =
          SessionManager.create_session!(
            result.user.id,
            result.workspace.id,
            session_metadata(conn)
          )

        conn
        |> put_session(:authenticated, true)
        |> put_session(:session_token, session.token)
        |> put_session(:user_id, result.user.id)
        |> put_session(:workspace_id, result.workspace.id)
        |> json(%{
          session: %{
            token: session.token,
            user_id: result.user.id,
            workspace_id: result.workspace.id
          },
          redirect: result.redirect
        })

      {:error, reason} ->
        render_error(conn, reason)
    end
  end

  @spec sign_up(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sign_up(conn, params) do
    case Service.sign_up(params) do
      {:ok, result} ->
        conn
        |> put_status(:created)
        |> json(%{
          user: to_payload(result.user),
          workspace: to_payload(result.workspace),
          confirmation_required: true
        })

      {:error, reason} ->
        render_error(conn, reason)
    end
  end

  @spec confirm_email(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def confirm_email(conn, params) do
    case Service.confirm_email(params) do
      {:ok, %{success: true}} ->
        json(conn, %{confirmed: true, redirect: "/auth?mode=sign_in&confirmed=1"})

      {:error, reason} ->
        render_error(conn, reason)
    end
  end

  @spec forgot_password(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def forgot_password(conn, params) do
    case Service.forgot_password(params) do
      {:ok, result} -> json(conn, result)
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec reset_password(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def reset_password(conn, params) do
    case Service.reset_password(params) do
      {:ok, result} -> json(conn, result)
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec oauth_google(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def oauth_google(conn, params) do
    case Service.begin_oauth("google", params) do
      {:ok, result} -> json(conn, result)
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec workspaces_current(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def workspaces_current(conn, _params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.current_workspace(context) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec sites_create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sites_create(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, site} <- Service.create_site(context, params) do
      conn |> put_status(:created) |> json(to_payload(site))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec sites_index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sites_index(conn, _params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.list_sites(context) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec sites_show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def sites_show(conn, %{"site_id" => site_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.get_site(context, site_id) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec integrations_connect(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def integrations_connect(conn, %{"site_id" => site_id, "provider" => provider} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.connect_integration(context, site_id, provider, params) do
      json(conn, to_payload(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec integrations_test(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def integrations_test(conn, %{"site_id" => site_id, "provider" => provider}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.test_integration(context, site_id, provider) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec integrations_update(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def integrations_update(conn, %{"site_id" => site_id, "provider" => provider} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.update_integration(context, site_id, provider, params) do
      json(conn, to_payload(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec keywords_research(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def keywords_research(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.keyword_research(context, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec briefs_create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def briefs_create(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, brief} <- Service.create_brief(context, params) do
      conn |> put_status(:created) |> json(to_payload(brief))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec briefs_show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def briefs_show(conn, %{"brief_id" => brief_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, brief} <- Service.get_brief(context, brief_id) do
      json(conn, to_payload(brief))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec site_inspector_run(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def site_inspector_run(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.run_site_inspector(context, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_create(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.create_article(context, params) do
      conn |> put_status(:created) |> json(payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_index(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.list_articles(context, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_show(conn, %{"article_id" => article_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.get_article(context, article_id) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_update(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_update(conn, %{"article_id" => article_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.update_article(context, article_id, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_generate_outline(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_generate_outline(conn, %{"article_id" => article_id} = params) do
    run_generation(conn, article_id, "generate_outline", params)
  end

  @spec articles_generate_draft(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_generate_draft(conn, %{"article_id" => article_id} = params) do
    run_generation(conn, article_id, "generate_draft", params)
  end

  @spec articles_regenerate_section(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_regenerate_section(conn, %{"article_id" => article_id} = params) do
    run_generation(conn, article_id, "regenerate_section", params)
  end

  @spec articles_seo_pass(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_seo_pass(conn, %{"article_id" => article_id} = params) do
    run_generation(conn, article_id, "seo_pass", params)
  end

  @spec articles_export(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_export(conn, %{"article_id" => article_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.export_article(context, article_id, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec youtube_import(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def youtube_import(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.import_youtube(context, params) do
      conn |> put_status(:created) |> json(payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec images_generate(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def images_generate(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.generate_image(context, params) do
      conn |> put_status(:created) |> json(payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec schedules_create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def schedules_create(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, schedule} <- Service.create_schedule(context, params) do
      conn |> put_status(:created) |> json(to_payload(schedule))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec schedules_index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def schedules_index(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.list_schedules(context, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec schedules_update(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def schedules_update(conn, %{"schedule_id" => schedule_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, schedule} <- Service.update_schedule(context, schedule_id, params) do
      json(conn, to_payload(schedule))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec schedules_pause(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def schedules_pause(conn, %{"schedule_id" => schedule_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, schedule} <- Service.pause_schedule(context, schedule_id) do
      json(conn, to_payload(schedule))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec articles_publish(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def articles_publish(conn, %{"article_id" => article_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.publish_article(context, article_id, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec gsc_connect(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def gsc_connect(conn, %{"site_id" => site_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, property} <- Service.gsc_connect(context, site_id, params) do
      json(conn, to_payload(property))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec gsc_sync(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def gsc_sync(conn, %{"site_id" => site_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.gsc_sync(context, site_id) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec analytics_summary(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def analytics_summary(conn, %{"site_id" => site_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.analytics_summary(context, site_id, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec visibility_projects_create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def visibility_projects_create(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, project} <- Service.create_visibility_project(context, params) do
      conn |> put_status(:created) |> json(to_payload(project))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec visibility_projects_scan(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def visibility_projects_scan(conn, %{"project_id" => project_id} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.run_visibility_scan(context, project_id, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec visibility_projects_results(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def visibility_projects_results(conn, %{"project_id" => project_id}) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.visibility_results(context, project_id) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec tools_run(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def tools_run(conn, %{"tool_slug" => tool_slug} = params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.run_micro_tool(context, tool_slug, params) do
      conn |> put_status(:created) |> json(payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec billing_usage(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def billing_usage(conn, _params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.billing_usage(context) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec billing_checkout(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def billing_checkout(conn, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.create_checkout(context, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec billing_portal(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def billing_portal(conn, _params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.create_portal(context) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec webhooks_stripe(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def webhooks_stripe(conn, params) do
    signature = get_req_header(conn, "x-signature") |> List.first()
    raw_body = conn.assigns[:raw_body] || Jason.encode!(params)

    case Service.process_webhook("lemon_squeezy", params, %{
           signature: signature,
           raw_body: raw_body
         }) do
      {:ok, result} -> json(conn, payloadize(result))
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec webhooks_shopify(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def webhooks_shopify(conn, params) do
    signature = get_req_header(conn, "x-shopify-hmac-sha256") |> List.first()
    raw_body = conn.assigns[:raw_body] || Jason.encode!(params)

    case Service.process_webhook("shopify", params, %{signature: signature, raw_body: raw_body}) do
      {:ok, result} -> json(conn, payloadize(result))
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec run_generation(Plug.Conn.t(), Ecto.UUID.t(), String.t(), map()) :: Plug.Conn.t()
  defp run_generation(conn, article_id, job_type, params) do
    with {:ok, context} <- auth_context(conn),
         {:ok, result} <- Service.run_article_generation(context, article_id, job_type, params) do
      json(conn, payloadize(result))
    else
      {:error, reason} -> render_error(conn, reason)
    end
  end

  @spec auth_context(Plug.Conn.t()) :: {:ok, map()} | {:error, :unauthorized}
  defp auth_context(conn) do
    case conn.assigns[:api_context] do
      %{user_id: user_id, workspace_id: workspace_id}
      when is_binary(user_id) and is_binary(workspace_id) ->
        {:ok, %{user_id: user_id, workspace_id: workspace_id}}

      _ ->
        {:error, :unauthorized}
    end
  end

  @spec load_auth_context(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  defp load_auth_context(conn, _opts) do
    case get_session(conn, :session_token) do
      token when is_binary(token) and token != "" ->
        case SessionManager.verify_and_rotate(token, session_metadata(conn)) do
          {:ok, context, rotated_token} ->
            conn
            |> put_session(:authenticated, true)
            |> put_session(:session_token, rotated_token)
            |> put_session(:user_id, context.user_id)
            |> put_session(:workspace_id, context.workspace_id)
            |> assign(:api_context, %{
              user_id: context.user_id,
              workspace_id: context.workspace_id
            })

          {:error, :invalid_session} ->
            conn
            |> put_session(:authenticated, false)
            |> configure_session(drop: true)
            |> put_status(:unauthorized)
            |> json(%{error: "unauthorized"})
            |> halt()
        end

      _ ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "unauthorized"})
        |> halt()
    end
  end

  @spec render_error(Plug.Conn.t(), term()) :: Plug.Conn.t()
  defp render_error(conn, reason) do
    status = status_for_reason(reason)

    conn
    |> put_status(status)
    |> json(%{error: reason_to_string(reason)})
  end

  @spec status_for_reason(term()) :: Plug.Conn.status()
  defp status_for_reason(reason) do
    case reason do
      :unauthorized -> :unauthorized
      :invalid_credentials -> :unauthorized
      :email_not_confirmed -> :forbidden
      :invalid_or_expired_token -> :unprocessable_entity
      :workspace_not_found -> :not_found
      :site_not_found -> :not_found
      :brief_not_found -> :not_found
      :article_not_found -> :not_found
      :schedule_not_found -> :not_found
      :visibility_project_not_found -> :not_found
      :gsc_property_not_connected -> :unprocessable_entity
      :connection_not_found -> :not_found
      :subscription_not_found -> :not_found
      :customer_portal_unavailable -> :unprocessable_entity
      :webhook_secret_missing -> :unprocessable_entity
      :webhook_signature_missing -> :unprocessable_entity
      :invalid_webhook_signature -> :unprocessable_entity
      :workspace_id_missing_from_webhook -> :unprocessable_entity
      :seed_keywords_required -> :unprocessable_entity
      :unsupported_provider -> :unprocessable_entity
      :unsupported_webhook_provider -> :unprocessable_entity
      _ -> :unprocessable_entity
    end
  end

  @spec reason_to_string(term()) :: String.t()
  defp reason_to_string(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp reason_to_string(reason) when is_binary(reason), do: reason
  defp reason_to_string(%Ecto.Changeset{}), do: "validation_failed"
  defp reason_to_string(_reason), do: "request_failed"

  @spec to_payload(struct()) :: map()
  defp to_payload(struct) do
    struct
    |> Map.from_struct()
    |> Map.drop([
      :__meta__,
      :password_hash,
      :token_hash,
      :encrypted_credentials,
      :oauth_access_token,
      :oauth_refresh_token,
      :webhook_secret
    ])
    |> Enum.map(fn {key, value} -> {key, payloadize(value)} end)
    |> Enum.into(%{})
  end

  @spec session_metadata(Plug.Conn.t()) :: keyword()
  defp session_metadata(conn) do
    user_agent = get_req_header(conn, "user-agent") |> List.first()
    ip_address = conn.remote_ip |> :inet.ntoa() |> to_string()

    [user_agent: user_agent, ip_address: ip_address]
  end

  @spec payloadize(term()) :: term()
  defp payloadize(%DateTime{} = value), do: DateTime.to_iso8601(value)
  defp payloadize(%NaiveDateTime{} = value), do: NaiveDateTime.to_iso8601(value)
  defp payloadize(%Date{} = value), do: Date.to_iso8601(value)
  defp payloadize(%Time{} = value), do: Time.to_iso8601(value)

  defp payloadize(value) when is_list(value), do: Enum.map(value, &payloadize/1)

  defp payloadize(value) when is_map(value) do
    if Map.has_key?(value, :__struct__) do
      to_payload(value)
    else
      Enum.map(value, fn {key, val} -> {key, payloadize(val)} end) |> Enum.into(%{})
    end
  end

  defp payloadize(value), do: value
end
