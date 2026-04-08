defmodule AutopublishAi.Api.GoogleSearchConsole do
  @moduledoc false

  @callback fetch_performance(String.t(), Date.t(), Date.t()) :: {:ok, map()} | {:error, term()}

  @spec fetch_performance(String.t(), Date.t(), Date.t()) :: {:ok, map()} | {:error, term()}
  def fetch_performance(property_id, start_date, end_date)
      when is_binary(property_id) and is_struct(start_date, Date) and is_struct(end_date, Date) do
    provider().fetch_performance(property_id, start_date, end_date)
  end

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :google_search_console_provider,
      AutopublishAi.Api.GoogleSearchConsole.HttpProvider
    )
  end
end

defmodule AutopublishAi.Api.GoogleSearchConsole.HttpProvider do
  @moduledoc false

  @behaviour AutopublishAi.Api.GoogleSearchConsole

  alias AutopublishAi.Integrations.HttpClient

  @token_url "https://oauth2.googleapis.com/token"
  @search_analytics_base_url "https://www.googleapis.com/webmasters/v3/sites"
  @page_row_limit 10
  @query_row_limit 10
  @date_row_limit 25_000

  @spec fetch_performance(String.t(), Date.t(), Date.t()) :: {:ok, map()} | {:error, term()}
  def fetch_performance(property_id, start_date, end_date)
      when is_binary(property_id) and is_struct(start_date, Date) and is_struct(end_date, Date) do
    with {:ok, access_token} <- fetch_access_token(),
         {:ok, daily_rows} <-
           query_rows(property_id, access_token, start_date, end_date, ["date"], @date_row_limit),
         {:ok, top_pages} <-
           query_rows(property_id, access_token, start_date, end_date, ["page"], @page_row_limit),
         {:ok, top_queries} <-
           query_rows(
             property_id,
             access_token,
             start_date,
             end_date,
             ["query"],
             @query_row_limit
           ) do
      {:ok,
       %{
         "daily_rows" => normalize_daily_rows(daily_rows),
         "top_pages" => normalize_ranked_rows(top_pages, "url"),
         "top_queries" => normalize_ranked_rows(top_queries, "query")
       }}
    end
  end

  @spec fetch_access_token() :: {:ok, String.t()} | {:error, term()}
  defp fetch_access_token do
    with {:ok, refresh_token} <-
           required_env("GOOGLE_SEARCH_CONSOLE_REFRESH_TOKEN", :gsc_refresh_token_missing),
         {:ok, client_id} <- required_env("GOOGLE_OAUTH_CLIENT_ID", :gsc_client_id_missing),
         {:ok, client_secret} <-
           required_env("GOOGLE_OAUTH_CLIENT_SECRET", :gsc_client_secret_missing) do
      HttpClient.request(:post, @token_url,
        headers: [{"content-type", "application/x-www-form-urlencoded"}],
        body:
          URI.encode_query(%{
            client_id: client_id,
            client_secret: client_secret,
            grant_type: "refresh_token",
            refresh_token: refresh_token
          })
      )
      |> case do
        {:ok, %Req.Response{status: status, body: %{"access_token" => access_token}}}
        when status in 200..299 and is_binary(access_token) and access_token != "" ->
          {:ok, access_token}

        {:ok, %Req.Response{status: status, body: body}} when status in 200..299 ->
          {:error, {:gsc_token_response_missing_access_token, body}}

        {:ok, %Req.Response{status: status, body: body}} ->
          {:error, {:gsc_token_http_error, status, body}}

        {:error, reason} ->
          {:error, {:gsc_token_transport_error, reason}}
      end
    end
  end

  @spec required_env(String.t(), atom()) :: {:ok, String.t()} | {:error, atom()}
  defp required_env(name, error_atom) do
    case System.get_env(name) do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, error_atom}
    end
  end

  @spec query_rows(String.t(), String.t(), Date.t(), Date.t(), [String.t()], pos_integer()) ::
          {:ok, [map()]} | {:error, term()}
  defp query_rows(property_id, access_token, start_date, end_date, dimensions, row_limit) do
    HttpClient.request(
      :post,
      search_analytics_url(property_id),
      headers: [
        {"authorization", "Bearer #{access_token}"},
        {"content-type", "application/json"}
      ],
      json: %{
        startDate: Date.to_iso8601(start_date),
        endDate: Date.to_iso8601(end_date),
        type: "web",
        dimensions: dimensions,
        rowLimit: row_limit
      },
      receive_timeout: 30_000
    )
    |> case do
      {:ok, %Req.Response{status: status, body: body}} when status in 200..299 ->
        {:ok, Map.get(body || %{}, "rows", [])}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error, {:gsc_query_http_error, status, body}}

      {:error, reason} ->
        {:error, {:gsc_query_transport_error, reason}}
    end
  end

  @spec search_analytics_url(String.t()) :: String.t()
  defp search_analytics_url(property_id) do
    encoded_property_id = URI.encode_www_form(property_id)
    "#{@search_analytics_base_url}/#{encoded_property_id}/searchAnalytics/query"
  end

  @spec normalize_daily_rows([map()]) :: [map()]
  defp normalize_daily_rows(rows) do
    rows
    |> Enum.map(&normalize_daily_row/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.sort_by(& &1["date"], Date)
  end

  @spec normalize_daily_row(map()) :: map() | nil
  defp normalize_daily_row(%{"keys" => [date_string | _rest]} = row) do
    case Date.from_iso8601(to_string(date_string)) do
      {:ok, date} ->
        %{
          "date" => date,
          "clicks" => normalize_count(Map.get(row, "clicks")),
          "impressions" => normalize_count(Map.get(row, "impressions")),
          "ctr" => normalize_float(Map.get(row, "ctr")),
          "average_position" => normalize_float(Map.get(row, "position"))
        }

      {:error, _reason} ->
        nil
    end
  end

  defp normalize_daily_row(_row), do: nil

  @spec normalize_ranked_rows([map()], String.t()) :: [map()]
  defp normalize_ranked_rows(rows, field_name) do
    rows
    |> Enum.map(&normalize_ranked_row(&1, field_name))
    |> Enum.reject(&is_nil/1)
  end

  @spec normalize_ranked_row(map(), String.t()) :: map() | nil
  defp normalize_ranked_row(%{"keys" => [value | _rest]} = row, field_name) do
    normalized_value = value |> to_string() |> String.trim()

    if normalized_value == "" do
      nil
    else
      %{
        field_name => normalized_value,
        "clicks" => normalize_count(Map.get(row, "clicks")),
        "impressions" => normalize_count(Map.get(row, "impressions")),
        "ctr" => normalize_float(Map.get(row, "ctr")),
        "average_position" => normalize_float(Map.get(row, "position"))
      }
    end
  end

  defp normalize_ranked_row(_row, _field_name), do: nil

  @spec normalize_count(term()) :: non_neg_integer()
  defp normalize_count(value) when is_integer(value) and value >= 0, do: value
  defp normalize_count(value) when is_float(value) and value >= 0, do: trunc(value)

  defp normalize_count(value) when is_binary(value) do
    case Integer.parse(value) do
      {parsed, ""} when parsed >= 0 -> parsed
      _ -> 0
    end
  end

  defp normalize_count(_value), do: 0

  @spec normalize_float(term()) :: float()
  defp normalize_float(value) when is_float(value), do: value
  defp normalize_float(value) when is_integer(value), do: value * 1.0

  defp normalize_float(value) when is_binary(value) do
    case Float.parse(value) do
      {parsed, ""} -> parsed
      _ -> 0.0
    end
  end

  defp normalize_float(_value), do: 0.0
end
