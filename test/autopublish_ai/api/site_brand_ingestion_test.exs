defmodule AutopublishAi.Api.SiteBrandIngestionTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Api.SiteBrandIngestion.HttpScraper

  @nextjs_html ~S"""
  <html>
    <head>
      <title>dryAPI | Thousands Of Models Through One AI API</title>
    </head>
    <body>
      <script>self.__next_f.push([1,"21:[\"$\",\"section\",null,{\"children\":\"Model Variety Without Integration Sprawl\"}]"])</script>
      <script>self.__next_f.push([1,"21:[\"$\",\"section\",null,{\"children\":\"11 Total Models. One Fast, Cheap API.\"}]"])</script>
      <script>self.__next_f.push([1,"21:[\"$\",\"section\",null,{\"children\":\"Use the OpenAI or OpenRouter client you already know, switch models across every category, and scale traffic on pricing built to stay lean.\"}]"])</script>
      <script>self.__next_f.push([1,"21:[\"$\",\"section\",null,{\"children\":\"$L11\"}]"])</script>
      <script>self.__next_f.push([1,"21:[\"$\",\"section\",null,{\"children\":\"404: This page could not be found.\"}]"])</script>
    </body>
  </html>
  """

  test "markdown_from_html extracts content from a Next.js payload" do
    markdown = HttpScraper.markdown_from_html(@nextjs_html)

    assert markdown =~ "Model Variety Without Integration Sprawl"
    assert markdown =~ "11 Total Models. One Fast, Cheap API."
    assert markdown =~ "Use the OpenAI or OpenRouter client you already know"
    refute markdown =~ "$L11"
    refute markdown =~ "404: This page could not be found."
  end
end
