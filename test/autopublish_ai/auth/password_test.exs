defmodule AutopublishAi.Auth.PasswordTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Auth.Password

  describe "hash/1 and verify/2" do
    test "produces a verifiable password hash" do
      password_hash = Password.hash("Password123!")

      assert password_hash =~ "pbkdf2_sha256$120000$"
      assert Password.verify("Password123!", password_hash)
      refute Password.verify("WrongPassword123!", password_hash)
    end

    test "returns false for malformed or missing stored hashes" do
      refute Password.verify("Password123!", "not-a-valid-hash")
      refute Password.verify("Password123!", nil)
    end
  end

  test "no_user_verify/0 executes the dummy hash path" do
    assert :ok = Password.no_user_verify()
  end
end
