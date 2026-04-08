defmodule AutopublishAi.Auth.SessionManager do
  @moduledoc "Persistent session manager with token hashing and rotation."

  import Ecto.Query

  alias AutopublishAi.Accounts
  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.AuthSession
  alias AutopublishAi.Api.Models.User
  alias AshAuthentication.Errors.UnconfirmedUser

  @default_ttl_seconds 60 * 60 * 24 * 30

  @type context :: %{
          user_id: Ecto.UUID.t(),
          workspace_id: Ecto.UUID.t(),
          session_id: Ecto.UUID.t()
        }

  @spec create_session!(Ecto.UUID.t(), Ecto.UUID.t(), keyword()) :: %{
          token: String.t(),
          context: context()
        }
  def create_session!(user_id, workspace_id, opts \\ []) do
    token = random_token()

    session =
      %AuthSession{}
      |> AuthSession.create_changeset(%{
        user_id: user_id,
        workspace_id: workspace_id,
        token_hash: hash_token(token),
        ip_address: Keyword.get(opts, :ip_address),
        user_agent: Keyword.get(opts, :user_agent),
        expires_at: DateTime.add(now(), ttl_seconds(), :second),
        last_seen_at: now()
      })
      |> Repo.insert!()

    %{
      token: token,
      context: %{user_id: user_id, workspace_id: workspace_id, session_id: session.id}
    }
  end

  @spec verify_and_rotate(String.t(), keyword()) ::
          {:ok, context(), String.t()} | {:error, :invalid_session}
  def verify_and_rotate(token, opts \\ []) do
    hashed = hash_token(token)

    case active_session(hashed) do
      nil ->
        {:error, :invalid_session}

      session ->
        new_token = random_token()

        session
        |> AuthSession.update_changeset(%{
          token_hash: hash_token(new_token),
          ip_address: Keyword.get(opts, :ip_address, session.ip_address),
          user_agent: Keyword.get(opts, :user_agent, session.user_agent),
          last_seen_at: now(),
          rotated_at: now(),
          expires_at: DateTime.add(now(), ttl_seconds(), :second)
        })
        |> Repo.update!()

        context = %{
          user_id: session.user_id,
          workspace_id: session.workspace_id,
          session_id: session.id
        }

        {:ok, context, new_token}
    end
  end

  @spec verify(String.t()) :: {:ok, context()} | {:error, :invalid_session}
  def verify(token) do
    token
    |> hash_token()
    |> active_session()
    |> case do
      nil ->
        {:error, :invalid_session}

      session ->
        {:ok,
         %{user_id: session.user_id, workspace_id: session.workspace_id, session_id: session.id}}
    end
  end

  @spec revoke_session(String.t()) :: :ok
  def revoke_session(token) do
    hashed = hash_token(token)

    query =
      from s in AuthSession,
        where: s.token_hash == ^hashed and is_nil(s.revoked_at)

    case Repo.one(query) do
      nil ->
        :ok

      session ->
        session
        |> AuthSession.update_changeset(%{revoked_at: now()})
        |> Repo.update!()

        :ok
    end
  end

  @spec hash_token(String.t()) :: String.t()
  defp hash_token(token) do
    :crypto.hash(:sha256, token)
    |> Base.encode16(case: :lower)
  end

  @spec active_session(String.t()) :: AuthSession.t() | nil
  defp active_session(hashed_token) do
    query =
      from s in AuthSession,
        where: s.token_hash == ^hashed_token and is_nil(s.revoked_at) and s.expires_at > ^now(),
        limit: 1

    Repo.one(query)
  end

  @spec ttl_seconds() :: non_neg_integer()
  defp ttl_seconds do
    case System.get_env("AUTH_SESSION_TTL_SECONDS") do
      nil ->
        @default_ttl_seconds

      value ->
        case Integer.parse(value) do
          {seconds, ""} when seconds > 0 -> seconds
          _ -> raise "AUTH_SESSION_TTL_SECONDS must be a positive integer"
        end
    end
  end

  @spec authenticate(String.t(), String.t()) ::
          {:ok, User.t()} | {:error, :invalid_credentials | :email_not_confirmed}
  def authenticate(email, password) do
    case Accounts.sign_in_with_password(String.downcase(String.trim(email)), password) do
      {:ok, auth_user} ->
        {:ok, Repo.get!(User, auth_user.id)}

      {:error, reason} ->
        if unconfirmed_user_error?(reason) do
          {:error, :email_not_confirmed}
        else
          {:error, :invalid_credentials}
        end
    end
  end

  @spec unconfirmed_user_error?(term()) :: boolean()
  defp unconfirmed_user_error?(%UnconfirmedUser{}), do: true

  defp unconfirmed_user_error?(%{errors: errors}) when is_list(errors) do
    Enum.any?(errors, &unconfirmed_user_error?/1)
  end

  defp unconfirmed_user_error?(%_module{} = error) do
    safe_exception_message_contains?(error, "confirm") or
      error
      |> Map.from_struct()
      |> Map.values()
      |> Enum.any?(&unconfirmed_user_error?/1)
  end

  defp unconfirmed_user_error?(error) when is_map(error) do
    error
    |> Map.values()
    |> Enum.any?(&unconfirmed_user_error?/1)
  end

  defp unconfirmed_user_error?(error) when is_list(error) do
    Enum.any?(error, &unconfirmed_user_error?/1)
  end

  defp unconfirmed_user_error?(error) when is_tuple(error) do
    error
    |> Tuple.to_list()
    |> Enum.any?(&unconfirmed_user_error?/1)
  end

  defp unconfirmed_user_error?(error) when is_binary(error) do
    String.contains?(String.downcase(error), "confirm")
  end

  defp unconfirmed_user_error?(_error), do: false

  @spec safe_exception_message_contains?(term(), String.t()) :: boolean()
  defp safe_exception_message_contains?(%{__exception__: true} = error, needle) do
    error
    |> Exception.message()
    |> String.downcase()
    |> String.contains?(needle)
  rescue
    Protocol.UndefinedError -> false
  end

  defp safe_exception_message_contains?(_error, _needle), do: false

  @spec random_token() :: String.t()
  defp random_token do
    :crypto.strong_rand_bytes(32)
    |> Base.url_encode64(padding: false)
  end

  @spec now() :: DateTime.t()
  defp now do
    DateTime.utc_now() |> DateTime.truncate(:second)
  end
end
