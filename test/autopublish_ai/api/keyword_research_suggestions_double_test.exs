defmodule AutopublishAi.Api.KeywordResearchSuggestionsDoubleTest do
  use ExUnit.Case, async: false

  import Double

  alias AutopublishAi.Api.KeywordResearchSuggestions

  setup do
    original_provider =
      Application.get_env(
        :autopublish_ai,
        :keyword_research_suggestions_provider,
        AutopublishAi.Api.KeywordResearchSuggestions.GoogleAutocomplete
      )

    on_exit(fn ->
      Application.put_env(
        :autopublish_ai,
        :keyword_research_suggestions_provider,
        original_provider
      )
    end)

    :ok
  end

  test "fetch uses an injected Double stub and records the call" do
    provider =
      KeywordResearchSuggestions
      |> stub(:fetch, fn "seo workflows", "Web", "en" ->
        {:ok, ["seo workflow", "content pipeline"]}
      end)

    Application.put_env(
      :autopublish_ai,
      :keyword_research_suggestions_provider,
      provider
    )

    assert {:ok, ["seo workflow", "content pipeline"]} =
             KeywordResearchSuggestions.fetch("seo workflows", "Web", "en")

    assert_receive {KeywordResearchSuggestions, :fetch, ["seo workflows", "Web", "en"]}
  end
end
