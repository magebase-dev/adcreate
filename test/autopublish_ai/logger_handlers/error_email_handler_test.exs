defmodule AutopublishAi.LoggerHandlers.ErrorEmailHandlerTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.LoggerHandlers.ErrorEmail

  defmodule StubMailer do
    @spec deliver(Swoosh.Email.t()) :: {:ok, map()}
    def deliver(email) do
      send(self(), {:delivered_email, email})
      {:ok, %{id: "stub-message-id"}}
    end
  end

  @spec handler_config() :: keyword()
  defp handler_config do
    [
      recipient: "alerts@example.com",
      sender_email: "alerts@autopublishai.com",
      sender_name: "AutoPublish AI",
      mailer: StubMailer
    ]
  end

  test "adding_handler validates required email configuration" do
    assert {:ok, %{config: config}} = ErrorEmail.adding_handler(%{config: handler_config()})
    assert config == handler_config()

    assert {:error, :missing_error_email_config} = ErrorEmail.adding_handler(%{})

    assert {:error, :invalid_error_email_config} =
             ErrorEmail.adding_handler(%{
               config: [
                 recipient: 123,
                 sender_email: "alerts@autopublishai.com",
                 sender_name: "AutoPublish AI",
                 mailer: StubMailer
               ]
             })
  end

  test "log/2 delegates to the notification mailer" do
    event = %{level: :error, msg: {:string, "boom"}, meta: %{request_id: "req-123"}}

    assert :ok = ErrorEmail.log(event, %{config: handler_config()})

    assert_received {:delivered_email,
                     %Swoosh.Email{subject: "[ERROR] AutoPublish AI production error"}}
  end
end
