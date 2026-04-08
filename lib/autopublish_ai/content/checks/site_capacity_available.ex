defmodule AutopublishAi.Content.Checks.SiteCapacityAvailable do
  @moduledoc false

  use Ash.Policy.SimpleCheck

  alias AutopublishAi.Billing.Entitlements

  @impl true
  def describe(_opts), do: "workspace has remaining site capacity"

  @impl true
  def match?(_actor, %{subject: %Ash.Changeset{} = changeset}, _opts) do
    workspace_id =
      Ash.Changeset.get_attribute(changeset, :workspace_id) ||
        Map.get(changeset.data, :workspace_id) ||
        raise("site capacity check requires workspace_id")

    case Entitlements.ensure_site_capacity_available(workspace_id) do
      :ok -> {:ok, true}
      {:error, :site_limit_reached} -> {:ok, false}
    end
  end

  def match?(_actor, _context, _opts),
    do: {:error, "site capacity check requires a changeset subject"}
end
