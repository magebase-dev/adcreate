defmodule AutopublishAi.Billing.PlanQuotas do
  @moduledoc "Plan-based quota source for managed theme hosting and SEO page limits."

  import Ecto.Query

  alias AutopublishAi.Repo
  alias AutopublishAi.Api.Models.PlanQuota
  alias AutopublishAi.Billing.Plans

  @static_quotas %{
    "free" => %{"managed_theme" => true, "max_pages" => 50, "storage_mb" => 100},
    "starter" => %{"managed_theme" => true, "max_pages" => 250, "storage_mb" => 500},
    "pro" => %{"managed_theme" => true, "max_pages" => 2500, "storage_mb" => 5000},
    "scale" => %{"managed_theme" => true, "max_pages" => 10_000, "storage_mb" => 20_000}
  }

  @spec limits_for(String.t()) :: map()
  def limits_for(plan_key) do
    query = from q in PlanQuota, where: q.plan_key == ^plan_key, limit: 1

    case Repo.one(query) do
      nil -> Map.get(@static_quotas, plan_key) || raise "unknown plan_key #{plan_key}"
      quota -> quota.limits_json
    end
  end

  @spec managed_theme_allowed?(String.t()) :: boolean()
  def managed_theme_allowed?(plan_key) do
    Plans.managed_theme_allowed?(plan_key) and limits_for(plan_key)["managed_theme"] == true
  end

  @spec max_pages(String.t()) :: non_neg_integer()
  def max_pages(plan_key) do
    Plans.max_pages(plan_key)
  end

  @spec storage_mb(String.t()) :: non_neg_integer()
  def storage_mb(plan_key) do
    Plans.storage_mb(plan_key)
  end
end
