defmodule AutopublishAi.Billing.PlansTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Api.ArticleGeneration
  alias AutopublishAi.Billing.Plans

  test "catalog exposes the new plan pricing and add-on math" do
    assert Plans.plan!("free").monthly_price_usd == 0
    assert Plans.plan!("starter").monthly_price_usd == 29
    assert Plans.plan!("pro").extra_site_price_usd == 30
    assert Plans.plan!("scale").extra_site_price_usd == 25

    assert Plans.effective_site_limit(%{plan_key: "free", extra_site_count: 0}) == 1
    assert Plans.effective_site_limit(%{plan_key: "pro", extra_site_count: 2}) == 3
    assert Plans.effective_post_limit(%{plan_key: "pro", extra_site_count: 2}) == 300
    assert Plans.effective_post_limit(%{plan_key: "scale", extra_site_count: 0}) == :unlimited
    assert Plans.effective_seat_limit(%{plan_key: "starter", extra_site_count: 0}) == 1
    assert Plans.effective_seat_limit(%{plan_key: "scale", extra_site_count: 3}) == 26
  end

  test "article generation model access matches the new plan tiers" do
    frontier_models = [
      "openai/gpt-5.4",
      "openai/gpt-5.3-codex",
      "anthropic/claude-sonnet-4.6",
      "google/gemini-3.1-pro-preview"
    ]

    assert ArticleGeneration.available_models_for_plan("free") == ["xiaomi/mimo-v2-flash"]
    assert ArticleGeneration.available_models_for_plan("starter") == ["minimax/minimax-m2.7"]
    assert ArticleGeneration.available_models_for_plan("pro") == frontier_models
    assert ArticleGeneration.available_models_for_plan("scale") == frontier_models

    assert ArticleGeneration.default_model_for_plan("free") == "xiaomi/mimo-v2-flash"
    assert ArticleGeneration.default_model_for_plan("starter") == "minimax/minimax-m2.7"
    assert ArticleGeneration.default_model_for_plan("pro") == "openai/gpt-5.4"
    assert ArticleGeneration.default_model_for_plan("scale") == "openai/gpt-5.4"

    assert ArticleGeneration.model_plan_label("xiaomi/mimo-v2-flash") == "Free"
    assert ArticleGeneration.model_plan_label("minimax/minimax-m2.7") == "Starter"
    assert ArticleGeneration.model_plan_label("openai/gpt-5.3-codex") == "Pro"
    assert ArticleGeneration.model_plan_label("google/gemini-3.1-pro-preview") == "Pro"
  end

  test "marketing pricing surfaces derive cards, faqs, comparison rows, and economics from one contract" do
    cards = Plans.marketing_plan_cards()

    assert Enum.map(cards, & &1.key) == ["free", "starter", "pro", "scale"]
    assert Enum.find(cards, &(&1.key == "starter")).price == "$29"
    assert Enum.find(cards, &(&1.key == "pro")).badge == "MOST POPULAR"
    assert Enum.find(cards, &(&1.key == "scale")).price == "$299"

    assert Enum.find(cards, &(&1.key == "scale")).note ==
             "10 sites · 20 seats · unlimited AI posts · +$25/site"

    assert "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview" in Enum.find(
             cards,
             &(&1.key == "pro")
           ).features

    comparison = Plans.plan_comparison()

    assert Enum.at(comparison.columns, 2).name == "Pro"

    assert Enum.any?(comparison.categories, fn category ->
             category.name == "Managed Sites & Publishing" and
               Enum.any?(category.rows, fn row ->
                 row.feature == "Extra client sites" and
                   row.values == ["✗", "✗", "+$30/mo each", "+$25/mo each"]
               end)
           end)

    faq = Plans.pricing_faq_items()

    assert Enum.any?(faq, fn item ->
             item.question == "How does per-site pricing work?" and
               String.contains?(item.answer, "Scale includes 10 sites")
           end)

    economics = Plans.agency_economics_story()

    assert economics.title == "Agency economics"

    assert Enum.any?(economics.metrics, fn metric ->
             metric.label == "Scale baseline" and metric.value == "$25/site"
           end)
  end
end
