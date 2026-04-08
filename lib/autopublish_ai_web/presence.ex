defmodule AutopublishAiWeb.Presence do
  @moduledoc "Phoenix Presence tracker for collaborative editing state."

  use Phoenix.Presence,
    otp_app: :autopublish_ai,
    pubsub_server: AutopublishAi.PubSub
end
