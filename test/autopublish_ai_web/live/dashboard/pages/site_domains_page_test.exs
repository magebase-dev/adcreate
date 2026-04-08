defmodule AutopublishAiWeb.Dashboard.Pages.SiteDomainsPageTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.SiteDomainsPage

  defp domain_wizard_form do
    to_form(%{"domain" => "", "dns_provider" => "manual"}, as: :domain_wizard)
  end

  test "renders the free-plan locked domain state" do
    html =
      render_component(&SiteDomainsPage.page_site_domains/1, %{
        workspace: %{plan_key: "free"},
        site: %{slug: "northstar", primary_domain: "northstar.autopublishai.com"},
        site_id: "northstar",
        domain_wizard_step: nil,
        domain_wizard_form: domain_wizard_form(),
        domain_wizard_result: nil,
        custom_domains: [],
        domain_entitlement: %{
          can_add?: false,
          limit_label: "Managed subdomain only",
          upgrade_label: "Upgrade to Starter",
          note: "Free keeps the site on its AutoPublish AI subdomain."
        }
      })

    assert html =~ "Managed subdomain only"
    assert html =~ "Upgrade to Starter"
    assert html =~ "Free keeps the site on its AutoPublish AI subdomain"
  end

  test "renders add-on guidance when a pro site already uses its custom domain slot" do
    html =
      render_component(&SiteDomainsPage.page_site_domains/1, %{
        workspace: %{plan_key: "pro"},
        site: %{slug: "northstar", primary_domain: "northstar.autopublishai.com"},
        site_id: "northstar",
        domain_wizard_step: nil,
        domain_wizard_form: domain_wizard_form(),
        domain_wizard_result: nil,
        custom_domains: [%{id: "dom-1", domain: "blog.client.com", status: "active"}],
        domain_entitlement: %{
          can_add?: false,
          limit_label: "1 of 1 custom domains used",
          upgrade_label: "Add another client site",
          note: "Each extra Pro site adds one custom domain and 100 AI posts."
        }
      })

    assert html =~ "blog.client.com"
    assert html =~ "1 of 1 custom domains used"
    assert html =~ "Add another client site"
    assert html =~ "100 AI posts"
  end

  test "renders the manual-only domain wizard step" do
    html =
      render_component(&SiteDomainsPage.page_site_domains/1, %{
        workspace: %{plan_key: "starter"},
        site: %{slug: "northstar", primary_domain: "northstar.autopublishai.com"},
        site_id: "northstar",
        domain_wizard_step: "provider",
        domain_wizard_form: domain_wizard_form(),
        domain_wizard_result: nil,
        custom_domains: [],
        domain_entitlement: %{
          can_add?: true,
          limit_label: "1 of 1 custom domains used",
          upgrade_label: "Upgrade to Pro",
          note: "Starter includes one custom domain."
        }
      })

    assert html =~ "Manual CNAME"
    assert html =~ "cname.autopublishai.com"
    assert html =~ "Back"
    assert html =~ "Create domain"
    refute html =~ "Cloudflare OAuth"
    refute html =~ "Route 53"
    refute html =~ "GoDaddy"
    refute html =~ "Namecheap"
    refute html =~ "Cloudflare zone ID"
  end
end
