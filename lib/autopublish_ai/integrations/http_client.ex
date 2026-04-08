defmodule AutopublishAi.Integrations.HttpClient do
  @moduledoc "HTTP wrapper with strict failure semantics and telemetry spans for provider integrations."

  @default_connect_timeout 5_000
  @default_receive_timeout 15_000

  @type request_options :: keyword()
  @type response_tuple :: {:ok, Req.Response.t()} | {:error, Exception.t()}

  @spec request(atom(), String.t(), request_options()) :: response_tuple
  def request(method, url, opts) when is_atom(method) and is_binary(url) do
    metadata = %{method: method, url: url}

    :telemetry.span([:autopublish_ai, :integration_http, :request], metadata, fn ->
      response =
        Req.request(
          method: method,
          url: url,
          headers: Keyword.get(opts, :headers, []),
          json: Keyword.get(opts, :json),
          body: Keyword.get(opts, :body),
          params: Keyword.get(opts, :params, %{}),
          connect_options: [
            timeout: Keyword.get(opts, :connect_timeout, @default_connect_timeout)
          ],
          receive_timeout: Keyword.get(opts, :receive_timeout, @default_receive_timeout)
        )

      case response do
        {:ok, %Req.Response{} = res} ->
          {{:ok, res}, Map.put(metadata, :status, res.status)}

        {:error, reason} ->
          {{:error, reason}, Map.put(metadata, :error, inspect(reason))}
      end
    end)
  end

  @spec require_success!(response_tuple, String.t()) :: Req.Response.t()
  def require_success!({:ok, %Req.Response{status: status} = response}, _context)
      when status in 200..299,
      do: response

  def require_success!({:ok, %Req.Response{} = response}, context) do
    raise "#{context} failed with status=#{response.status} body=#{inspect(response.body)}"
  end

  def require_success!({:error, reason}, context) do
    raise "#{context} transport error=#{inspect(reason)}"
  end
end
