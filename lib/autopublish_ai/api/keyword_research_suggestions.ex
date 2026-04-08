defmodule AutopublishAi.Api.KeywordResearchSuggestions do
  @moduledoc false

  @callback fetch(String.t(), String.t(), String.t()) :: {:ok, [String.t()]} | {:error, term()}

  @spec fetch(String.t(), String.t(), String.t()) :: {:ok, [String.t()]} | {:error, term()}
  def fetch(seed_keyword, platform, locale) do
    provider().fetch(seed_keyword, platform, locale)
  end

  @spec provider() :: module()
  def provider do
    Application.get_env(
      :autopublish_ai,
      :keyword_research_suggestions_provider,
      AutopublishAi.Api.KeywordResearchSuggestions.GoogleAutocomplete
    )
  end
end

defmodule AutopublishAi.Api.KeywordResearchSuggestions.GoogleAutocomplete do
  @moduledoc false

  @behaviour AutopublishAi.Api.KeywordResearchSuggestions

  @suggestions_url "https://suggestqueries.google.com/complete/search"

  @spec fetch(String.t(), String.t(), String.t()) :: {:ok, [String.t()]} | {:error, term()}
  def fetch(seed_keyword, platform, locale) do
    with {:ok, response} <-
           Req.get(@suggestions_url,
             params: request_params(seed_keyword, platform, locale),
             receive_timeout: 10_000
           ),
         {:ok, suggestions} <- parse_suggestions(response.body) do
      {:ok, suggestions}
    end
  end

  @spec request_params(String.t(), String.t(), String.t()) :: keyword()
  defp request_params(seed_keyword, "YouTube", locale) do
    [client: "youtube", ds: "yt", hl: locale, q: seed_keyword]
  end

  defp request_params(seed_keyword, _platform, locale) do
    [client: "firefox", hl: locale, q: seed_keyword]
  end

  @spec parse_suggestions(term()) :: {:ok, [String.t()]} | {:error, term()}
  defp parse_suggestions(%{"suggestions" => suggestions}) when is_list(suggestions) do
    suggestions
    |> Enum.map(&suggestion_value/1)
    |> Enum.reject(&is_nil/1)
    |> then(&{:ok, &1})
  end

  defp parse_suggestions(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, [_seed, suggestions | _]} when is_list(suggestions) ->
        suggestions
        |> Enum.map(&suggestion_value/1)
        |> Enum.reject(&is_nil/1)
        |> then(&{:ok, &1})

      {:ok, %{"suggestions" => suggestions}} when is_list(suggestions) ->
        suggestions
        |> Enum.map(&suggestion_value/1)
        |> Enum.reject(&is_nil/1)
        |> then(&{:ok, &1})

      {:ok, _} ->
        {:error, :unexpected_keyword_suggestion_response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp parse_suggestions(_body), do: {:error, :unexpected_keyword_suggestion_response}

  @spec suggestion_value(term()) :: String.t() | nil
  defp suggestion_value(%{"value" => value}) when is_binary(value), do: String.trim(value)
  defp suggestion_value(%{"suggestion" => value}) when is_binary(value), do: String.trim(value)
  defp suggestion_value(value) when is_binary(value), do: String.trim(value)
  defp suggestion_value(_value), do: nil
end
