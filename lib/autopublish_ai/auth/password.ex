defmodule AutopublishAi.Auth.Password do
  @moduledoc "PBKDF2 password helpers that keep the auth flow dependency-free."

  @iterations 120_000
  @salt_bytes 16
  @hash_bytes 32
  @scheme "pbkdf2_sha256"

  @spec hash(String.t()) :: String.t()
  def hash(password) when is_binary(password) do
    salt = :crypto.strong_rand_bytes(@salt_bytes)
    digest = derive(password, salt)

    [
      @scheme,
      Integer.to_string(@iterations),
      Base.url_encode64(salt, padding: false),
      Base.url_encode64(digest, padding: false)
    ]
    |> Enum.join("$")
  end

  @spec verify(String.t(), String.t() | nil) :: boolean()
  def verify(password, stored_hash) when is_binary(password) and is_binary(stored_hash) do
    case String.split(stored_hash, "$") do
      [@scheme, iterations_string, encoded_salt, encoded_digest] ->
        iterations = String.to_integer(iterations_string)
        salt = Base.url_decode64!(encoded_salt, padding: false)
        expected = Base.url_decode64!(encoded_digest, padding: false)
        actual = derive(password, salt, iterations, byte_size(expected))

        Plug.Crypto.secure_compare(actual, expected)

      _ ->
        false
    end
  end

  def verify(_password, _stored_hash), do: false

  @spec no_user_verify() :: :ok
  def no_user_verify do
    _ = derive("no-user", "no-user-salt", @iterations, @hash_bytes)
    :ok
  end

  @spec derive(String.t(), binary(), pos_integer(), pos_integer()) :: binary()
  defp derive(password, salt, iterations \\ @iterations, hash_bytes \\ @hash_bytes) do
    :crypto.pbkdf2_hmac(:sha256, password, salt, iterations, hash_bytes)
  end
end
