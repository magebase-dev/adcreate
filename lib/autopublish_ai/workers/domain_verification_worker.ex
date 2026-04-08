defmodule AutopublishAi.Workers.DomainVerificationWorker do
  @moduledoc """
  Oban worker that verifies a custom domain's DNS CNAME record and updates
  the CustomDomain resource status accordingly.

  Steps:
  1. Load the CustomDomain record by ID (using the stored workspace_id as tenant).
  2. Resolve the CNAME chain for the domain using `:inet_res`.
  3. If any step in the chain points to `cname.autopublishai.com`, call `:mark_active`.
  4. Otherwise call `:mark_failed`.
  5. Broadcast the result on the `"site_domains:{site_id}"` PubSub topic so the
     LiveView on `/dashboard/sites/:site_id/domains` can render the updated status
     without requiring a manual page refresh.
  """

  use Oban.Worker, queue: :default, max_attempts: 3

  alias AutopublishAi.Content.Resources.CustomDomain

  @cname_target "cname.autopublishai.com"

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, String.t()}
  def perform(%Oban.Job{args: %{"domain_id" => domain_id, "workspace_id" => workspace_id}}) do
    with {:ok, domain} <- fetch_domain(domain_id, workspace_id),
         :ok <- verify_cname(domain.domain) do
      activate_domain(domain, workspace_id)
    else
      {:error, :not_found} ->
        # Record deleted between enqueue and execution — not an error.
        :ok

      {:error, :cname_mismatch} ->
        case fetch_domain(domain_id, workspace_id) do
          {:ok, domain} -> fail_domain(domain, workspace_id)
          _ -> :ok
        end
    end
  end

  # ── Private ────────────────────────────────────────────────────────────────

  @spec fetch_domain(String.t(), String.t()) ::
          {:ok, CustomDomain.t()} | {:error, :not_found}
  defp fetch_domain(domain_id, workspace_id) do
    case Ash.get(
           CustomDomain,
           domain_id,
           domain: AutopublishAi.Content,
           tenant: workspace_id
         ) do
      {:ok, domain} -> {:ok, domain}
      {:error, _} -> {:error, :not_found}
    end
  end

  @spec verify_cname(String.t()) :: :ok | {:error, :cname_mismatch}
  defp verify_cname(hostname) do
    charlist_host = String.to_charlist(hostname)

    case :inet_res.lookup(charlist_host, :in, :cname, timeout: 5000) do
      [] ->
        {:error, :cname_mismatch}

      cname_targets ->
        target_charlist = String.to_charlist(@cname_target)

        if Enum.any?(cname_targets, fn t ->
             t == target_charlist or List.to_string(t) == @cname_target
           end) do
          :ok
        else
          {:error, :cname_mismatch}
        end
    end
  end

  @spec activate_domain(CustomDomain.t(), String.t()) :: :ok | {:error, term()}
  defp activate_domain(domain, workspace_id) do
    changeset =
      Ash.Changeset.for_update(domain, :mark_active, %{},
        domain: AutopublishAi.Content,
        tenant: workspace_id
      )

    case Ash.update(changeset) do
      {:ok, updated_domain} ->
        broadcast(updated_domain.site_id, updated_domain)
        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end

  @spec fail_domain(CustomDomain.t(), String.t()) :: :ok | {:error, term()}
  defp fail_domain(domain, workspace_id) do
    changeset =
      Ash.Changeset.for_update(domain, :mark_failed, %{},
        domain: AutopublishAi.Content,
        tenant: workspace_id
      )

    case Ash.update(changeset) do
      {:ok, updated_domain} ->
        broadcast(updated_domain.site_id, updated_domain)
        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end

  @spec broadcast(String.t(), CustomDomain.t()) :: :ok
  defp broadcast(site_id, domain) do
    Phoenix.PubSub.broadcast(
      AutopublishAi.PubSub,
      "site_domains:#{site_id}",
      {:domain_status_updated, domain}
    )
  end
end
