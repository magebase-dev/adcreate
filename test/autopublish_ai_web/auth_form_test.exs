defmodule AutopublishAiWeb.AuthFormTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.Auth.SignInForm
  alias AutopublishAiWeb.Auth.SignUpForm

  test "sign in form is backed by AshPhoenix form data" do
    assert %Phoenix.HTML.Form{source: %AshPhoenix.Form{resource: AutopublishAi.Accounts.User}} =
             SignInForm.form()
  end

  test "sign up form is backed by AshPhoenix form data" do
    assert %Phoenix.HTML.Form{source: %AshPhoenix.Form{resource: AutopublishAi.Accounts.User}} =
             SignUpForm.form()
  end
end
