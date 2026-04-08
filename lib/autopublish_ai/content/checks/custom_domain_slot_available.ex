defmodule AutopublishAi.Content.Checks.CustomDomainSlotAvailable do
  @moduledoc false

  use Ash.Policy.SimpleCheck

  alias AutopublishAi.Billing.Entitlements

  @impl true
  def describe(_opts), do: "site can attach a custom domain on the current plan"

  @impl true
  def match?(_actor, %{subject: %Ash.Changeset{} = changeset}, _opts) do
    workspace_id =
      Ash.Changeset.get_attribute(changeset, :workspace_id) ||
        Map.get(changeset.data, :workspace_id) ||
        raise("custom domain check requires workspace_id")

    site_id =
      Ash.Changeset.get_attribute(changeset, :site_id) ||
        Map.get(changeset.data, :site_id) ||
        raise("custom domain check requires site_id")

    {:ok, Entitlements.site_custom_domain_slot_available?(workspace_id, site_id)}
  end

  def match?(_actor, _context, _opts),
    do: {:error, "custom domain check requires a changeset subject"}
end
