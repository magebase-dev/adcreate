defmodule AutopublishAi.Vault do
  @moduledoc "Cloak vault for encrypted Ash attributes."

  use Cloak.Vault, otp_app: :autopublish_ai
end
