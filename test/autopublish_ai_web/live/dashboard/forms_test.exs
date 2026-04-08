defmodule AutopublishAiWeb.Dashboard.FormsTest do
  use ExUnit.Case, async: true

  alias AutopublishAiWeb.Dashboard.CreateSiteForm
  alias AutopublishAiWeb.Dashboard.DomainWizardForm
  alias AutopublishAiWeb.Dashboard.SiteSettingsForm

  test "create site form rejects unsupported webflow cms types" do
    changeset =
      CreateSiteForm.changeset(%CreateSiteForm{}, %{
        "name" => "Northstar Editorial",
        "slug" => "northstar-editorial",
        "primary_domain" => "https://northstar.example.com",
        "cms_type" => "webflow"
      })

    refute changeset.valid?

    assert {:cms_type, {"is invalid", _}} =
             Enum.find(changeset.errors, fn {field, _} -> field == :cms_type end)
  end

  test "site settings form rejects unsupported webflow cms types" do
    changeset =
      SiteSettingsForm.changeset(%SiteSettingsForm{}, %{
        "name" => "Northstar Editorial",
        "slug" => "northstar-editorial",
        "primary_domain" => "https://northstar.example.com",
        "landing_page_url" => "https://northstar.example.com",
        "brand_name" => "Northstar",
        "default_language" => "en",
        "cms_type" => "webflow"
      })

    refute changeset.valid?

    assert {:cms_type, {"is invalid", _}} =
             Enum.find(changeset.errors, fn {field, _} -> field == :cms_type end)
  end

  test "domain wizard accepts manual dns and rejects provider automation values" do
    manual_changeset =
      DomainWizardForm.changeset(%DomainWizardForm{}, %{
        "domain" => "blog.example.com",
        "dns_provider" => "manual"
      })

    assert manual_changeset.valid?

    automated_changeset =
      DomainWizardForm.changeset(%DomainWizardForm{}, %{
        "domain" => "blog.example.com",
        "dns_provider" => "cloudflare"
      })

    refute automated_changeset.valid?

    assert {:dns_provider, {"is invalid", _}} =
             Enum.find(automated_changeset.errors, fn {field, _} -> field == :dns_provider end)
  end

  test "domain wizard accepts full http urls for pasted domains" do
    changeset =
      DomainWizardForm.changeset(%DomainWizardForm{}, %{
        "domain" => "HTTPS://Blog.Example.com/path/",
        "dns_provider" => "manual"
      })

    assert changeset.valid?
  end
end
