defmodule AutopublishAi.Accounts do
  @moduledoc "Ash domain for user registration and password authentication."

  use Ash.Domain,
    extensions: [AshPhoenix]

  resources do
    resource AutopublishAi.Accounts.User do
      define :register_with_google,
        action: :register_with_google,
        args: [:user_info, :oauth_tokens]

      define :register_with_password,
        action: :register_with_password,
        args: [:email, :password, :password_confirmation, :name]

      define :sign_in_with_password,
        action: :sign_in_with_password,
        args: [:email, :password]
    end
  end
end
