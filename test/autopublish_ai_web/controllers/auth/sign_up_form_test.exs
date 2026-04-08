defmodule AutopublishAiWeb.Auth.SignUpFormTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.Auth.SignUpForm

  test "requires a matching password confirmation" do
    invalid_changeset =
      SignUpForm.changeset(%SignUpForm{}, %{
        "name" => "Browser Signup User",
        "email" => "user@example.com",
        "password" => "Password123!",
        "password_confirmation" => "Mismatch123!"
      })

    refute invalid_changeset.valid?
    assert Keyword.has_key?(invalid_changeset.errors, :password_confirmation)

    valid_changeset =
      SignUpForm.changeset(%SignUpForm{}, %{
        "name" => "Browser Signup User",
        "email" => "user@example.com",
        "password" => "Password123!",
        "password_confirmation" => "Password123!"
      })

    assert valid_changeset.valid?
  end
end
