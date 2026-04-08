defmodule AutopublishAi.Api.ReqLlm do
  @moduledoc false

  @spec generate_text(
          ReqLLM.model_input(),
          String.t() | [struct()] | ReqLLM.Context.t(),
          keyword()
        ) ::
          {:ok, binary() | map()}
          | {:error, {:http_error, pos_integer(), term()}}
          | {:error, term()}
  def generate_text(model_spec, messages, opts \\ []) do
    case req_llm_module().generate_text(model_spec, messages, opts) do
      {:ok, response} ->
        case response_module().text(response) do
          text when is_binary(text) -> {:ok, text}
          _ -> {:error, :unexpected_response_body}
        end

      {:error, %{status: status, response_body: body}}
      when is_integer(status) and status in 200..299 ->
        {:ok, body}

      {:error, %{status: status, response_body: body}} when is_integer(status) ->
        {:error, {:http_error, status, body}}

      {:error, %{response_body: body}} ->
        {:ok, body}

      {:error, reason} ->
        {:error, reason}
    end
  rescue
    FunctionClauseError ->
      {:error, %Jason.DecodeError{data: "", position: 0, token: nil}}
  end

  @spec generate_object(
          ReqLLM.model_input(),
          String.t() | [struct()] | ReqLLM.Context.t(),
          keyword(),
          keyword()
        ) ::
          {:ok, map()} | {:error, {:http_error, pos_integer(), term()}} | {:error, term()}
  def generate_object(model_spec, messages, schema, opts \\ []) do
    case req_llm_module().generate_object(model_spec, messages, schema, opts) do
      {:ok, response} ->
        parse_generated_object(response)

      {:error, %{status: status, response_body: body}} when is_integer(status) ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @spec embed(ReqLLM.model_input(), String.t() | [String.t()], keyword()) ::
          {:ok, [float()] | [[float()]]}
          | {:error, {:http_error, pos_integer(), term()}}
          | {:error, term()}
  def embed(model_spec, input, opts \\ []) do
    case req_llm_module().embed(model_spec, input, opts) do
      {:ok, embeddings} ->
        {:ok, embeddings}

      {:error, %{status: status, response_body: body}} when is_integer(status) ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp stringify_keys(value) when is_map(value) do
    value
    |> Enum.map(fn {key, nested} -> {to_string(key), stringify_keys(nested)} end)
    |> Map.new()
  end

  defp stringify_keys(value) when is_list(value), do: Enum.map(value, &stringify_keys/1)
  defp stringify_keys(value), do: value

  @spec parse_generated_object(term()) :: {:ok, map()} | {:error, term()}
  defp parse_generated_object(response) when is_map(response) and not is_struct(response),
    do: {:ok, stringify_keys(response)}

  defp parse_generated_object(response) when is_list(response),
    do: {:ok, stringify_keys(response)}

  defp parse_generated_object(response) do
    case response_module().object(response) do
      object when is_map(object) ->
        {:ok, stringify_keys(object)}

      object when is_list(object) ->
        {:ok, stringify_keys(object)}

      _ ->
        case response_module().text(response) do
          text when is_binary(text) ->
            case Jason.decode(text) do
              {:ok, object} -> {:ok, stringify_keys(object)}
              {:error, reason} -> {:error, reason}
            end

          _ ->
            {:error, :unexpected_response_body}
        end
    end
  end

  @spec req_llm_module() :: module()
  defp req_llm_module do
    Application.get_env(:autopublish_ai, :req_llm_module, ReqLLM)
  end

  @spec response_module() :: module()
  defp response_module do
    Module.concat(req_llm_module(), Response)
  end
end
