defmodule AutopublishAiWeb.Dashboard.BillingPageTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  alias AutopublishAi.Billing.Plans
  alias AutopublishAiWeb.Dashboard.BillingPage

  defp billing_summary(overrides \\ %{}) do
    Map.merge(
      %{
        site_count: 1,
        site_limit: 1,
        extra_site_count: 0,
        seat_count: 1,
        seat_limit: 1,
        custom_domain_count: 0,
        custom_domain_limit: 1,
        ai_post_limit_label: "100 AI posts",
        extra_site_copy: "$30/site adds 100 AI posts",
        model_access_copy: "GPT-5.4, GPT-5.3 Codex, Claude Sonnet 4.6, Gemini 3.1 Pro Preview"
      },
      overrides
    )
  end

  test "renders the free starter pro and scale pricing contract" do
    html =
      render_component(&BillingPage.page_billing/1, %{
        billing_period: "monthly",
        site_id: "northstar",
        workspace: %{plan_key: "pro"},
        billing_summary: billing_summary()
      })

    assert html =~ "Free"
    assert html =~ "Starter"
    assert html =~ "Pro"
    assert html =~ "Scale"
    assert html =~ "$49"
    assert html =~ "$99"
    assert html =~ "$399"
    assert html =~ "$30/site adds 100 AI posts"
    assert html =~ "$25/site adds 100 AI posts + 2 seats"
    assert html =~ "GPT-5.4"
    assert html =~ "GPT-5.3 Codex"
    assert html =~ "Claude Sonnet 4.6"
    assert html =~ "Gemini 3.1 Pro Preview"
  end

  test "renders usage state for scale workspaces with extra site capacity" do
    html =
      render_component(&BillingPage.page_billing/1, %{
        billing_period: "monthly",
        site_id: "northstar",
        workspace: %{plan_key: "scale"},
        billing_summary:
          billing_summary(%{
            site_count: 12,
            site_limit: 12,
            extra_site_count: 2,
            seat_count: 24,
            seat_limit: 24,
            custom_domain_count: 11,
            custom_domain_limit: 12,
            ai_post_limit_label: "Unlimited AI posts",
            extra_site_copy: "$25/site adds 100 AI posts + 2 seats"
          })
      })

    assert html =~ "12 of 12 client sites"
    assert html =~ "24 of 24 seats"
    assert html =~ "11 of 12 custom domains"
    assert html =~ "2 extra sites active"
    assert html =~ "Unlimited AI posts"
  end

  test "reuses the canonical pricing contract for plan-card notes and features" do
    html =
      render_component(&BillingPage.page_billing/1, %{
        billing_period: "monthly",
        site_id: "northstar",
        workspace: %{plan_key: "scale"},
        billing_summary:
          billing_summary(%{
            site_count: 10,
            site_limit: 10,
            seat_count: 20,
            seat_limit: 20,
            custom_domain_count: 10,
            custom_domain_limit: 10,
            ai_post_limit_label: "Unlimited AI posts",
            extra_site_copy: "$25/site adds 100 AI posts + 2 seats"
          })
      })

    pro_card = Enum.find(Plans.marketing_plan_cards(), &(&1.key == "pro"))
    scale_card = Enum.find(Plans.marketing_plan_cards(), &(&1.key == "scale"))

    assert html =~ pro_card.note
    assert html =~ scale_card.note

    assert html =~ "$25/site adds 100 AI posts + 2 seats"
    assert html =~ "Unlimited AI posts"
    assert html =~ "Priority publishing infra"
  end

  test "renders discounted annual-equivalent prices when annual billing is selected" do
    html =
      render_component(&BillingPage.page_billing/1, %{
        billing_period: "annual",
        site_id: "northstar",
        workspace: %{plan_key: "pro"},
        billing_summary: billing_summary()
      })

    assert html =~ "Current plan: <strong>Pro · $79/mo</strong>"
    assert html =~ "$39"
    assert html =~ "$79"
    assert html =~ "$319"
    refute html =~ "$49"
    refute html =~ "$99"
    refute html =~ "$399"
    refute html =~ "$30/site adds 100 AI posts"
    refute html =~ "$25/site adds 100 AI posts + 2 seats"
  end
end
