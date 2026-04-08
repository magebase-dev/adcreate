defmodule AutopublishAi.Notifications.ErrorEmailTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Notifications.ErrorEmail

  defmodule StubMailer do
    def deliver(email) do
      send(self(), {:delivered_email, email})
      {:ok, %{id: "stub-message-id"}}
    end
  end

  describe "notify/2" do
    test "emails error logs to the alert mailbox" do
      event = %{
        level: :error,
        msg: {:string, "Health check failed"},
        meta: %{
          crash_reason: {%RuntimeError{message: "boom"}, []},
          file: ~c"lib/autopublish_ai_web/controllers/api/health_controller.ex",
          line: 21,
          mfa: {AutopublishAiWeb.Api.HealthController, :show, 2},
          request_id: "req-123"
        }
      }

      assert :ok =
               ErrorEmail.notify(event,
                 recipient: "magebase.dev@gmail.com",
                 sender_email: "alerts@autopublishai.com",
                 sender_name: "AutoPublish AI",
                 mailer: StubMailer
               )

      assert_received {:delivered_email, %Swoosh.Email{} = email}
      assert email.to == [{"", "magebase.dev@gmail.com"}]
      assert email.from == {"AutoPublish AI", "alerts@autopublishai.com"}
      assert email.subject == "[ERROR] AutoPublish AI production error"
      assert email.text_body =~ "Level: error"
      assert email.text_body =~ "Message: Health check failed"
      assert email.text_body =~ "Module: AutopublishAiWeb.Api.HealthController"
      assert email.text_body =~ "Function: show/2"

      assert email.text_body =~
               "File: lib/autopublish_ai_web/controllers/api/health_controller.ex"

      assert email.text_body =~ "Line: 21"
      assert email.text_body =~ "Request ID: req-123"
    end

    test "emails critical logs too" do
      event = %{
        level: :critical,
        msg: {:string, "node is down"},
        meta: %{}
      }

      assert :ok =
               ErrorEmail.notify(event,
                 recipient: "magebase.dev@gmail.com",
                 sender_email: "alerts@autopublishai.com",
                 sender_name: "AutoPublish AI",
                 mailer: StubMailer
               )

      assert_received {:delivered_email,
                       %Swoosh.Email{subject: "[CRITICAL] AutoPublish AI production error"}}
    end

    test "skips warning logs" do
      event = %{
        level: :warning,
        msg: {:string, "disk space low"},
        meta: %{}
      }

      assert :ok =
               ErrorEmail.notify(event,
                 recipient: "magebase.dev@gmail.com",
                 sender_email: "alerts@autopublishai.com",
                 sender_name: "AutoPublish AI",
                 mailer: StubMailer
               )

      refute_received {:delivered_email, _email}
    end
  end
end
