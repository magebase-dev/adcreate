defmodule AutopublishAi.Billing.Entitlements do
  @moduledoc "Workspace entitlement calculations shared by services, policies, and LiveViews."

  import Ecto.Query

  alias AutopublishAi.Api.Models.Site
  alias AutopublishAi.Api.Models.Subscription
  alias AutopublishAi.Api.Models.TeamInvite
  alias AutopublishAi.Api.Models.WorkspaceMembership
  alias AutopublishAi.Billing.Plans
  alias AutopublishAi.Repo

  @spec subscription_state(Ecto.UUID.t()) :: Subscription.t()
  def subscription_state(workspace_id) do
    Repo.get_by(Subscription, workspace_id: workspace_id) ||
      %Subscription{
        workspace_id: workspace_id,
        provider: "lemon_squeezy",
        plan_key: "free",
        billing_interval: "monthly",
        status: "active",
        extra_site_count: 0
      }
  end

  @spec site_count(Ecto.UUID.t()) :: non_neg_integer()
  def site_count(workspace_id) do
    Repo.aggregate(from(site in Site, where: site.workspace_id == ^workspace_id), :count, :id)
  end

  @spec active_member_count(Ecto.UUID.t()) :: non_neg_integer()
  def active_member_count(workspace_id) do
    Repo.aggregate(
      from(membership in WorkspaceMembership, where: membership.workspace_id == ^workspace_id),
      :count,
      :id
    )
  end

  @spec pending_invite_count(Ecto.UUID.t()) :: non_neg_integer()
  def pending_invite_count(workspace_id) do
    now = DateTime.utc_now()

    Repo.aggregate(
      from(invite in TeamInvite,
        where:
          invite.workspace_id == ^workspace_id and is_nil(invite.accepted_at) and
            invite.expires_at > ^now
      ),
      :count,
      :id
    )
  end

  @spec reserved_seat_count(Ecto.UUID.t()) :: non_neg_integer()
  def reserved_seat_count(workspace_id) do
    active_member_count(workspace_id) + pending_invite_count(workspace_id)
  end

  @spec total_custom_domain_count(Ecto.UUID.t()) :: non_neg_integer()
  def total_custom_domain_count(workspace_id) do
    Repo.one(
      from(domain in "custom_domains",
        where:
          field(domain, :workspace_id) == type(^workspace_id, Ecto.UUID) and
            is_nil(field(domain, :archived_at)),
        select: count()
      )
    ) || 0
  end

  @spec site_custom_domain_count(Ecto.UUID.t()) :: non_neg_integer()
  def site_custom_domain_count(site_id) do
    Repo.one(
      from(domain in "custom_domains",
        where:
          field(domain, :site_id) == type(^site_id, Ecto.UUID) and
            is_nil(field(domain, :archived_at)),
        select: count()
      )
    ) || 0
  end

  @spec site_limit(Ecto.UUID.t()) :: non_neg_integer()
  def site_limit(workspace_id) do
    workspace_id |> subscription_state() |> Plans.effective_site_limit()
  end

  @spec seat_limit(Ecto.UUID.t()) :: non_neg_integer()
  def seat_limit(workspace_id) do
    workspace_id |> subscription_state() |> Plans.effective_seat_limit()
  end

  @spec custom_domain_limit(Ecto.UUID.t()) :: non_neg_integer()
  def custom_domain_limit(workspace_id) do
    workspace_id |> subscription_state() |> Plans.effective_custom_domain_limit()
  end

  @spec ensure_site_capacity_available(Ecto.UUID.t()) :: :ok | {:error, :site_limit_reached}
  def ensure_site_capacity_available(workspace_id) do
    if site_count(workspace_id) < site_limit(workspace_id) do
      :ok
    else
      {:error, :site_limit_reached}
    end
  end

  @spec ensure_reserved_seat_capacity_available(Ecto.UUID.t()) ::
          :ok | {:error, :seat_limit_reached}
  def ensure_reserved_seat_capacity_available(workspace_id) do
    if reserved_seat_count(workspace_id) < seat_limit(workspace_id) do
      :ok
    else
      {:error, :seat_limit_reached}
    end
  end

  @spec ensure_reserved_seat_capacity_consistent(Ecto.UUID.t()) ::
          :ok | {:error, :seat_limit_reached}
  def ensure_reserved_seat_capacity_consistent(workspace_id) do
    if reserved_seat_count(workspace_id) <= seat_limit(workspace_id) do
      :ok
    else
      {:error, :seat_limit_reached}
    end
  end

  @spec site_custom_domain_slot_available?(Ecto.UUID.t(), Ecto.UUID.t()) :: boolean()
  def site_custom_domain_slot_available?(workspace_id, site_id) do
    subscription = subscription_state(workspace_id)
    plan_key = subscription.plan_key || raise("subscription is missing plan_key")

    Plans.custom_domain_limit_for_site(plan_key) > 0 and site_custom_domain_count(site_id) < 1
  end

  @spec billing_summary(Ecto.UUID.t()) :: map()
  def billing_summary(workspace_id) do
    subscription = subscription_state(workspace_id)
    plan_key = subscription.plan_key || raise("subscription is missing plan_key")

    %{
      plan_key: plan_key,
      current_plan_name: Plans.display_name(plan_key),
      extra_site_count: Plans.extra_site_count(subscription),
      site_count: site_count(workspace_id),
      site_limit: Plans.effective_site_limit(subscription),
      seat_count: reserved_seat_count(workspace_id),
      seat_limit: Plans.effective_seat_limit(subscription),
      custom_domain_count: total_custom_domain_count(workspace_id),
      custom_domain_limit: Plans.effective_custom_domain_limit(subscription),
      ai_post_limit_label: Plans.ai_post_limit_label(subscription),
      extra_site_copy: Plans.add_on_copy(plan_key),
      model_access_copy: Plans.plan!(plan_key).model_access_copy
    }
  end

  @spec team_seat_summary(Ecto.UUID.t()) :: map()
  def team_seat_summary(workspace_id) do
    summary = billing_summary(workspace_id)
    plan_key = summary.plan_key

    %{
      used: summary.seat_count,
      limit: summary.seat_limit,
      at_capacity?: summary.seat_count >= summary.seat_limit,
      upgrade_label: team_upgrade_label(plan_key),
      note: team_note(summary)
    }
  end

  @spec domain_entitlement(Ecto.UUID.t(), Ecto.UUID.t()) :: map()
  def domain_entitlement(workspace_id, site_id) do
    subscription = subscription_state(workspace_id)
    plan_key = subscription.plan_key || raise("subscription is missing plan_key")
    domain_count = site_custom_domain_count(site_id)
    can_add? = site_custom_domain_slot_available?(workspace_id, site_id)

    %{
      can_add?: can_add?,
      limit_label: domain_limit_label(plan_key, domain_count),
      upgrade_label: domain_upgrade_label(plan_key),
      note: domain_note(plan_key)
    }
  end

  @spec team_upgrade_label(String.t()) :: String.t()
  defp team_upgrade_label("free"), do: "Upgrade to Starter"
  defp team_upgrade_label("starter"), do: "Upgrade to Pro"
  defp team_upgrade_label("pro"), do: "Upgrade to Scale"
  defp team_upgrade_label("scale"), do: "Manage add-ons"

  @spec team_note(map()) :: String.t()
  defp team_note(%{plan_key: "starter"}) do
    "Starter includes 1 seat. Pro keeps 1 seat. Scale starts at 20 seats."
  end

  defp team_note(%{plan_key: "pro"}) do
    "Pro keeps 1 seat even when you add extra client sites. Scale adds +2 seats per extra site."
  end

  defp team_note(%{plan_key: "scale", extra_site_count: extra_site_count}) do
    if extra_site_count > 0 do
      "#{extra_site_count} extra sites active. Each extra Scale site unlocks +2 seats."
    else
      "Scale includes 20 seats and each extra site unlocks +2 more seats."
    end
  end

  defp team_note(%{plan_key: "free"}) do
    "Free keeps a single workspace seat until you move to a paid plan."
  end

  @spec domain_limit_label(String.t(), non_neg_integer()) :: String.t()
  defp domain_limit_label("free", _domain_count), do: "Managed subdomain only"
  defp domain_limit_label(_plan_key, domain_count), do: "#{domain_count} of 1 custom domains used"

  @spec domain_upgrade_label(String.t()) :: String.t()
  defp domain_upgrade_label("free"), do: "Upgrade to Starter"
  defp domain_upgrade_label("starter"), do: "Upgrade to Pro"
  defp domain_upgrade_label("pro"), do: "Add another client site"
  defp domain_upgrade_label("scale"), do: "Manage add-ons"

  @spec domain_note(String.t()) :: String.t()
  defp domain_note("free"), do: "Free keeps the site on its AutoPublish AI subdomain."
  defp domain_note("starter"), do: "Starter includes one custom domain for your single site."
  defp domain_note("pro"), do: "Each extra Pro site adds one custom domain and 100 AI posts."

  defp domain_note("scale"),
    do: "Each extra Scale site adds one custom domain, 100 AI posts, and +2 seats."
end
