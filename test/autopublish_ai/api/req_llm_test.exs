defmodule AutopublishAi.Api.ReqLlmTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.ReqLlm

  defmodule StubReqLlm do
    defmodule Response do
      defstruct [:text, :object]

      def text(%__MODULE__{text: text}), do: text
      def text(_response), do: nil

      def object(%__MODULE__{object: object}), do: object
      def object(_response), do: nil
    end

    def generate_text("binary-text", _messages, _opts), do: {:ok, %Response{text: "hello"}}
    def generate_text("non-binary-text", _messages, _opts), do: {:ok, %Response{text: 123}}

    def generate_text("http-2xx", _messages, _opts),
      do: {:error, %{status: 204, response_body: %{accepted: true}}}

    def generate_text("http-4xx", _messages, _opts),
      do: {:error, %{status: 503, response_body: %{error: "down"}}}

    def generate_text("body-only", _messages, _opts),
      do: {:error, %{response_body: %{fallback: true}}}

    def generate_text("reason", _messages, _opts), do: {:error, :boom}

    def generate_object("map-object", _messages, _schema, _opts),
      do: {:ok, %Response{object: %{outer: %{inner_key: 1}, list: [%{foo: :bar}]}}}

    def generate_object("list-object", _messages, _schema, _opts),
      do: {:ok, %Response{object: [%{outer_key: %{inner: 1}}]}}

    def generate_object("text-json", _messages, _schema, _opts),
      do: {:ok, %Response{text: "{\"foo\":{\"bar\":1}}"}}

    def generate_object("text-invalid", _messages, _schema, _opts),
      do: {:ok, %Response{text: "{"}}

    def generate_object("text-missing", _messages, _schema, _opts),
      do: {:ok, %Response{text: nil}}

    def generate_object("plain-map", _messages, _schema, _opts),
      do: {:ok, %{outer: %{inner_key: 1}, list: [%{foo: :bar}]}}

    def generate_object("plain-list", _messages, _schema, _opts),
      do: {:ok, [%{outer_key: %{inner: 1}}]}

    def generate_object("http-error", _messages, _schema, _opts),
      do: {:error, %{status: 502, response_body: %{error: "bad"}}}

    def generate_object("reason", _messages, _schema, _opts), do: {:error, :boom}

    def embed("embed-ok", _input, _opts), do: {:ok, [0.1, 0.2]}

    def embed("embed-http", _input, _opts),
      do: {:error, %{status: 429, response_body: %{error: "rate_limited"}}}

    def embed("embed-reason", _input, _opts), do: {:error, :boom}
  end

  setup do
    original_req_llm_module = Application.get_env(:autopublish_ai, :req_llm_module)

    Application.put_env(:autopublish_ai, :req_llm_module, StubReqLlm)

    on_exit(fn ->
      if is_nil(original_req_llm_module) do
        Application.delete_env(:autopublish_ai, :req_llm_module)
      else
        Application.put_env(:autopublish_ai, :req_llm_module, original_req_llm_module)
      end
    end)

    :ok
  end

  test "generate_text normalizes response bodies and HTTP errors" do
    assert {:ok, "hello"} = ReqLlm.generate_text("binary-text", [], [])
    assert {:error, :unexpected_response_body} = ReqLlm.generate_text("non-binary-text", [], [])
    assert {:ok, %{accepted: true}} = ReqLlm.generate_text("http-2xx", [], [])

    assert {:error, {:http_error, 503, %{error: "down"}}} =
             ReqLlm.generate_text("http-4xx", [], [])

    assert {:ok, %{fallback: true}} = ReqLlm.generate_text("body-only", [], [])
    assert {:error, :boom} = ReqLlm.generate_text("reason", [], [])
  end

  test "generate_text rescues clause errors from the underlying provider" do
    assert {:error, %Jason.DecodeError{data: "", position: 0, token: nil}} =
             ReqLlm.generate_text("missing-clause", [], [])
  end

  test "generate_object normalizes maps, lists, response text, and errors" do
    assert {:ok, %{"outer" => %{"inner_key" => 1}, "list" => [%{"foo" => :bar}]}} =
             ReqLlm.generate_object("map-object", [], %{}, [])

    assert {:ok, [%{"outer_key" => %{"inner" => 1}}]} =
             ReqLlm.generate_object("list-object", [], %{}, [])

    assert {:ok, %{"foo" => %{"bar" => 1}}} =
             ReqLlm.generate_object("text-json", [], %{}, [])

    assert {:error, %Jason.DecodeError{}} = ReqLlm.generate_object("text-invalid", [], %{}, [])

    assert {:error, :unexpected_response_body} =
             ReqLlm.generate_object("text-missing", [], %{}, [])

    assert {:ok, %{"outer" => %{"inner_key" => 1}, "list" => [%{"foo" => :bar}]}} =
             ReqLlm.generate_object("plain-map", [], %{}, [])

    assert {:ok, [%{"outer_key" => %{"inner" => 1}}]} =
             ReqLlm.generate_object("plain-list", [], %{}, [])

    assert {:error, {:http_error, 502, %{error: "bad"}}} =
             ReqLlm.generate_object("http-error", [], %{}, [])

    assert {:error, :boom} = ReqLlm.generate_object("reason", [], %{}, [])
  end

  test "embed passes through embeddings and normalizes errors" do
    assert {:ok, [0.1, 0.2]} = ReqLlm.embed("embed-ok", [], [])

    assert {:error, {:http_error, 429, %{error: "rate_limited"}}} =
             ReqLlm.embed("embed-http", [], [])

    assert {:error, :boom} = ReqLlm.embed("embed-reason", [], [])
  end
end
