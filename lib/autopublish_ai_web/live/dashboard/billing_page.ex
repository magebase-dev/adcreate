defmodule AutopublishAiWeb.Dashboard.BillingPage do
  @moduledoc "Billing page content for the dashboard."

  use AutopublishAiWeb, :html

  alias AutopublishAi.Billing.Plans

  attr :billing_period, :string, required: true
  attr :site_id, :string, default: nil
  attr :workspace, :map, required: true
  attr :billing_summary, :map, default: %{}

  @spec page_billing(map()) :: Phoenix.LiveView.Rendered.t()
  def page_billing(assigns) do
    current_plan_key =
      Map.get(assigns.workspace, :plan_key) || raise("workspace is missing plan_key")

    current_plan = Plans.plan!(current_plan_key)
    current_plan_display_price = dashboard_display_monthly_price(current_plan_key)

    plans =
      Enum.map(Plans.marketing_plan_cards(), fn plan ->
        plan_data = Plans.plan!(plan.key)

        plan
        |> Map.put(:monthly_price_usd, plan_data.monthly_price_usd)
        |> Map.put(:display_monthly_price_usd, dashboard_display_monthly_price(plan.key))
        |> Map.put(:extra_site_price_usd, plan_data.extra_site_price_usd || 0)
        |> Map.put(:current, plan.key == current_plan_key)
        |> Map.put(:featured, plan.key == "pro")
      end)

    upgrade_target = Plans.upgrade_target(current_plan_key)
    upgrade_plan = if upgrade_target, do: Plans.plan!(upgrade_target), else: nil

    assigns =
      assigns
      |> assign(:plans, plans)
      |> assign(:current_plan, current_plan)
      |> assign(:current_plan_display_price, current_plan_display_price)
      |> assign(:upgrade_target, upgrade_target)
      |> assign(:upgrade_plan, upgrade_plan)

    ~H"""
    <div class="db-page db-page--billing">
      <div class="db-page-header db-page-header--dark">
        <h1 class="db-page-title db-page-title--light">Subscription</h1>
        <.salad_button class="db-billing-manage-link" variant="ghost" size="sm" phx-click="open_billing_portal" phx-disable-with="Opening portal...">Manage</.salad_button>
      </div>

      <div class="db-billing-current-plan">
        <span>Current plan: <strong><%= @current_plan.name %> · <%= billing_period_price(@current_plan_display_price, @billing_period) %>/mo</strong></span>
        <%= if @upgrade_target do %>
          <.salad_button phx-click="start_checkout" phx-disable-with="Opening checkout..." phx-value-plan={@upgrade_target} phx-value-interval={@billing_period}>Upgrade to <%= @upgrade_plan.name %></.salad_button>
        <% else %>
          <.salad_button phx-click="open_billing_portal" phx-disable-with="Opening portal...">Manage add-ons</.salad_button>
        <% end %>
      </div>

      <div class="db-billing-toggle" aria-label="Billing period">
        <button
          class={"db-billing-toggle__btn" <> if(@billing_period == "monthly", do: " db-billing-toggle__btn--active", else: "")}
          type="button"
          aria-pressed={@billing_period == "monthly"}
          phx-click="set_billing_period"
          phx-value-period="monthly"
        >
          Monthly
        </button>
        <button
          class={"db-billing-toggle__btn" <> if(@billing_period == "annual", do: " db-billing-toggle__btn--active", else: "")}
          type="button"
          aria-pressed={@billing_period == "annual"}
          phx-click="set_billing_period"
          phx-value-period="annual"
        >
          Annual <span class="db-billing-toggle__badge">save 2 months</span>
        </button>
      </div>

      <div class="db-kpi-row">
        <article class="db-card">
          <p class="db-state-card__eyebrow">Client sites</p>
          <h2 class="db-card__title"><%= Map.get(@billing_summary, :site_count, 0) %> of <%= Map.get(@billing_summary, :site_limit, Plans.effective_site_limit(@current_plan.key)) %> client sites</h2>
          <p class="db-muted"><%= if Map.get(@billing_summary, :extra_site_count, 0) > 0, do: "#{Map.get(@billing_summary, :extra_site_count)} extra sites active", else: billing_period_copy(@current_plan.dashboard_note, Map.get(@current_plan, :extra_site_price_usd) || 0, @billing_period) %></p>
        </article>

        <article class="db-card">
          <p class="db-state-card__eyebrow">Seats</p>
          <h2 class="db-card__title"><%= Map.get(@billing_summary, :seat_count, 0) %> of <%= Map.get(@billing_summary, :seat_limit, Plans.effective_seat_limit(@current_plan.key)) %> seats</h2>
          <p class="db-muted"><%= billing_period_copy(Map.get(@billing_summary, :extra_site_copy) || @current_plan.upgrade_copy, Map.get(@current_plan, :extra_site_price_usd) || 0, @billing_period) %></p>
        </article>

        <article class="db-card">
          <p class="db-state-card__eyebrow">Custom domains</p>
          <h2 class="db-card__title"><%= Map.get(@billing_summary, :custom_domain_count, 0) %> of <%= Map.get(@billing_summary, :custom_domain_limit, Plans.effective_custom_domain_limit(@current_plan.key)) %> custom domains</h2>
          <p class="db-muted">Each paid site includes one custom domain. Free stays on the AutoPublish AI subdomain.</p>
        </article>

        <article class="db-card">
          <p class="db-state-card__eyebrow">AI posts</p>
          <h2 class="db-card__title"><%= Map.get(@billing_summary, :ai_post_limit_label, Plans.ai_post_limit_label(@current_plan.key)) %></h2>
          <p class="db-muted"><%= Map.get(@billing_summary, :model_access_copy, @current_plan.model_access_copy) %></p>
        </article>
      </div>

      <p class="db-section-label db-section-label--light">PLAN TIERS</p>

      <div class="db-billing-grid">
        <%= for plan <- @plans do %>
          <div class={"db-billing-card#{if plan.featured, do: " db-billing-card--featured", else: ""}#{if plan.current, do: " db-billing-card--current", else: ""}"}>
            <%= if plan.featured do %>
              <span class="db-billing-badge db-billing-badge--featured">BEST FIT</span>
            <% end %>
            <p class="db-billing-card__name"><%= plan.name %></p>
            <div class="db-billing-card__price">
              <strong class="db-billing-card__amount"><%= billing_period_price(plan.display_monthly_price_usd, @billing_period) %></strong>
              <span class="db-billing-card__period">per month</span>
            </div>
            <p :if={plan.per_site != nil} class="db-billing-card__note"><%= billing_period_per_site_copy(plan.per_site, plan.monthly_price_usd, Map.get(plan, :extra_site_price_usd) || 0, @billing_period) %></p>
            <p class="db-billing-card__note"><%= billing_period_copy(plan.note, Map.get(plan, :extra_site_price_usd) || 0, @billing_period) %></p>
            <ul class="db-billing-card__features">
              <%= for f <- Plans.billing_features(plan.key) do %>
                <li><%= billing_period_copy(f, Map.get(plan, :extra_site_price_usd) || 0, @billing_period) %></li>
              <% end %>
            </ul>
            <%= if plan.current do %>
              <.salad_button variant="ghost" type="button" disabled>Current Plan</.salad_button>
            <% else %>
              <.salad_button variant={if plan.key == "pro", do: "lime", else: "primary"} type="button" phx-click="start_checkout" phx-disable-with="Opening checkout..." phx-value-plan={plan.key} phx-value-interval={@billing_period}>
                <%= if plan.key == "scale", do: "Scale now", else: "Choose #{plan.name}" %>
              </.salad_button>
            <% end %>
          </div>
        <% end %>
      </div>
    </div>
    """
  end

  @spec billing_period_price(non_neg_integer(), String.t()) :: String.t()
  defp billing_period_price(monthly_price_usd, "annual") do
    "$#{billing_period_amount(monthly_price_usd, "annual")}"
  end

  defp billing_period_price(monthly_price_usd, _billing_period), do: "$#{monthly_price_usd}"

  @spec billing_period_amount(non_neg_integer(), String.t()) :: non_neg_integer()
  defp billing_period_amount(monthly_price_usd, "annual"), do: round(monthly_price_usd * 0.8)
  defp billing_period_amount(monthly_price_usd, _billing_period), do: monthly_price_usd

  @spec billing_period_copy(String.t() | nil, non_neg_integer(), String.t()) :: String.t() | nil
  defp billing_period_copy(nil, _extra_site_price_usd, _billing_period), do: nil

  defp billing_period_copy(copy, extra_site_price_usd, billing_period) do
    annual_price = billing_period_amount(extra_site_price_usd, billing_period)

    copy
    |> String.replace("$#{extra_site_price_usd}/site", "$#{annual_price}/site")
    |> String.replace("$#{extra_site_price_usd}", "$#{annual_price}")
  end

  @spec billing_period_per_site_copy(
          String.t() | nil,
          non_neg_integer(),
          non_neg_integer(),
          String.t()
        ) :: String.t() | nil
  defp billing_period_per_site_copy(
         nil,
         _monthly_price_usd,
         _extra_site_price_usd,
         _billing_period
       ),
       do: nil

  defp billing_period_per_site_copy(copy, monthly_price_usd, extra_site_price_usd, billing_period) do
    annual_monthly_price = billing_period_amount(monthly_price_usd, billing_period)
    annual_extra_site_price = billing_period_amount(extra_site_price_usd, billing_period)

    copy
    |> String.replace("$#{monthly_price_usd}", "$#{annual_monthly_price}")
    |> String.replace("$#{extra_site_price_usd}", "$#{annual_extra_site_price}")
  end

  @spec dashboard_display_monthly_price(String.t()) :: non_neg_integer()
  defp dashboard_display_monthly_price("free"), do: 0
  defp dashboard_display_monthly_price("starter"), do: 49
  defp dashboard_display_monthly_price("pro"), do: 99
  defp dashboard_display_monthly_price("scale"), do: 399
  defp dashboard_display_monthly_price(plan_key), do: Plans.plan!(plan_key).monthly_price_usd
end
