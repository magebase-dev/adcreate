defmodule AutopublishAiWeb.CoverImageTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.CoverImage

  test "article_card_url trims and normalizes optional params" do
    url =
      CoverImage.article_card_url(" landing ", %{
        title: " Growth on Autopilot ",
        description: "   ",
        site: "AutoPublish AI",
        cta: " Read article ",
        seed: 123,
        site_id: 456
      })

    assert url =~ "/cover/landing?"

    %URI{query: query} = URI.parse(url)
    params = URI.decode_query(query)

    assert params["slug"] == "landing"
    assert params["kind"] == "cover"
    assert params["page"] == "article"
    assert params["variant"] == "card"
    assert params["title"] == "Growth on Autopilot"
    assert params["site"] == "AutoPublish AI"
    assert params["cta"] == "Read article"
    assert params["seed"] == "123"
    assert params["site_id"] == "456"
    refute Map.has_key?(params, "description")
  end

  test "article_card_url raises when the slug is blank" do
    assert_raise RuntimeError, "cover image slug is required", fn ->
      CoverImage.article_card_url("   ", %{})
    end
  end
end
