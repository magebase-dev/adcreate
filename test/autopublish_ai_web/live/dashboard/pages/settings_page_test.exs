defmodule AutopublishAiWeb.Dashboard.Pages.SettingsPageTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias AutopublishAiWeb.Dashboard.Pages.SettingsPage

  defp settings_form(values) do
    to_form(values, as: :settings)
  end

  test "lists the documented workspace settings tabs" do
    assert SettingsPage.workspace_settings_tabs() == [
             {"Audiences", "audiences"},
             {"Content Options", "content-options"},
             {"Image Generation", "image-generation"},
             {"Integrations", "integrations"}
           ]
  end

  test "renders the audiences form controls" do
    html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "audiences",
        integrations: [],
        site_id: nil,
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "Agency owners",
            "secondary_audience" => "Marketing teams",
            "article_length" => "Long (2,000 words)",
            "writing_style" => "Professional",
            "ai_model" => "",
            "visual_source" => "ai",
            "image_style" => "Illustrative",
            "images_per_article" => 3
          })
      })

    assert html =~ "Settings"
    assert html =~ "settings-page__tab-bar"
    assert html =~ "salad-button--ghost"
    assert html =~ "db-tab--active"
    assert html =~ "Primary Audience"
    assert html =~ "Secondary Audience"
    assert html =~ "Save Changes"
  end

  test "renders the content options tab with a hidden model for non-advanced plans" do
    html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "content-options",
        integrations: [],
        site_id: "site-1",
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "Long (2,000 words)",
            "writing_style" => "Professional",
            "ai_model" => "",
            "visual_source" => "ai",
            "image_style" => "",
            "images_per_article" => 1
          })
      })

    assert html =~ "Default model: minimax/minimax-m2.7"
    assert html =~ ~s(type="hidden" name="settings[ai_model]")
    refute html =~ "Select an OpenRouter model"
  end

  test "renders selectable frontier AI models for pro plans" do
    html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "content-options",
        integrations: [],
        site_id: "site-1",
        workspace: %{plan_key: "pro"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "Medium (1,500 words)",
            "writing_style" => "Educational",
            "ai_model" => "openai/gpt-5.3-codex",
            "visual_source" => "stock",
            "image_style" => "",
            "images_per_article" => 3
          })
      })

    assert html =~ "Select an OpenRouter model"
    assert html =~ "openai/gpt-5.4"
    assert html =~ "openai/gpt-5.3-codex"
    assert html =~ "anthropic/claude-sonnet-4.6"
    assert html =~ "google/gemini-3.1-pro-preview"
    refute html =~ ~s(type="hidden" name="settings[ai_model]")
  end

  test "renders the image generation tab controls with source and count defaults" do
    html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "image-generation",
        integrations: [],
        site_id: "site-1",
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "",
            "writing_style" => "",
            "ai_model" => "",
            "visual_source" => "stock",
            "image_style" => "Illustrative",
            "images_per_article" => 3
          })
      })

    assert html =~ "Image Style"
    assert html =~ "Image Source"
    assert html =~ "Images per Article"
    assert html =~ "AI images"
    assert html =~ "Stock images"
    assert html =~ "Abstract / Editorial"
    assert html =~ "1 (cover only)"
    assert html =~ "3 (cover + 2 in article)"
    assert html =~ "5 (cover + 4)"
    assert html =~ "Save Changes"
  end

  test "renders the integrations and membership tabs plus the unknown fallback" do
    integrations = [
      %{
        slug: "wordpress",
        icon: "W",
        name: "WordPress",
        category: "CMS",
        body: "Connect a live blog"
      }
    ]

    integrations_html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "integrations",
        integrations: integrations,
        site_id: "site-1",
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "",
            "writing_style" => "",
            "ai_model" => "",
            "visual_source" => "ai",
            "image_style" => "",
            "images_per_article" => 1
          })
      })

    assert integrations_html =~ "Choose a site to connect integrations."
    assert integrations_html =~ "Connect WordPress"

    access_html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "access",
        integrations: [],
        site_id: "site-1",
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "",
            "writing_style" => "",
            "ai_model" => "",
            "visual_source" => "ai",
            "image_style" => "",
            "images_per_article" => 1
          })
      })

    assert access_html =~ "Unknown settings tab"

    unknown_html =
      render_component(&SettingsPage.page_settings/1, %{
        settings_tab: "unknown",
        integrations: [],
        site_id: nil,
        workspace: %{plan_key: "starter"},
        workspace_settings_form:
          settings_form(%{
            "primary_audience" => "",
            "secondary_audience" => "",
            "article_length" => "",
            "writing_style" => "",
            "ai_model" => "",
            "visual_source" => "ai",
            "image_style" => "",
            "images_per_article" => 1
          })
      })

    assert unknown_html =~ "Unknown settings tab"
  end
end
