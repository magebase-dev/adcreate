defmodule AutopublishAi.LoggerHandlers.ErrorEmail do
  @moduledoc false

  @behaviour :logger_handler

  require Logger

  alias AutopublishAi.Notifications.ErrorEmail

  @type handler_config :: %{
          required(:config) => keyword(),
          optional(atom()) => term()
        }

  @impl true
  @spec adding_handler(handler_config()) :: {:ok, handler_config()} | {:error, term()}
  def adding_handler(%{config: config} = handler_config) do
    case validate_config(config) do
      :ok -> {:ok, handler_config}
      {:error, reason} -> {:error, reason}
    end
  end

  def adding_handler(_config), do: {:error, :missing_error_email_config}

  @impl true
  @spec log(map(), handler_config()) :: :ok
  def log(event, %{config: config}) do
    ErrorEmail.notify(event, config)
    :ok
  end

  @spec validate_config(keyword()) :: :ok | {:error, term()}
  defp validate_config(config) do
    with {:ok, recipient} when is_binary(recipient) <- Keyword.fetch(config, :recipient),
         {:ok, sender_email} when is_binary(sender_email) <- Keyword.fetch(config, :sender_email),
         {:ok, sender_name} when is_binary(sender_name) <- Keyword.fetch(config, :sender_name),
         {:ok, mailer} when is_atom(mailer) <- Keyword.fetch(config, :mailer) do
      :ok
    else
      :error -> {:error, :missing_error_email_config}
      _ -> {:error, :invalid_error_email_config}
    end
  end
end
