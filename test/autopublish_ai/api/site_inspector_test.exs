defmodule AutopublishAi.Api.SiteInspector.DelegationStub do
  @behaviour AutopublishAi.Api.SiteInspector

  @impl true
  def inspect_site(url, opts) do
    send(self(), {:site_inspector_called, url, opts})
    {:ok, %{"url" => url, "opts" => opts}}
  end
end

defmodule AutopublishAi.Api.SiteInspectorTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Api.SiteInspector

  setup do
    original_provider = Application.get_env(:autopublish_ai, :site_inspector_provider)

    on_exit(fn ->
      if is_nil(original_provider) do
        Application.delete_env(:autopublish_ai, :site_inspector_provider)
      else
        Application.put_env(:autopublish_ai, :site_inspector_provider, original_provider)
      end
    end)

    :ok
  end

  test "provider falls back to the http implementation" do
    Application.delete_env(:autopublish_ai, :site_inspector_provider)

    assert SiteInspector.provider() == AutopublishAi.Api.SiteInspector.HttpProvider
  end

  test "provider returns the configured implementation" do
    Application.put_env(
      :autopublish_ai,
      :site_inspector_provider,
      AutopublishAi.Api.SiteInspector.DelegationStub
    )

    assert SiteInspector.provider() == AutopublishAi.Api.SiteInspector.DelegationStub
  end

  test "inspect_site delegates to the configured provider" do
    Application.put_env(
      :autopublish_ai,
      :site_inspector_provider,
      AutopublishAi.Api.SiteInspector.DelegationStub
    )

    assert {:ok, %{"url" => "https://example.com", "opts" => [page_limit: 2]}} =
             SiteInspector.inspect_site("https://example.com", page_limit: 2)

    assert_received {:site_inspector_called, "https://example.com", [page_limit: 2]}
  end

  test "inspect_site passes empty opts when none are provided" do
    Application.put_env(
      :autopublish_ai,
      :site_inspector_provider,
      AutopublishAi.Api.SiteInspector.DelegationStub
    )

    assert {:ok, %{"url" => "https://example.com", "opts" => []}} =
             SiteInspector.inspect_site("https://example.com")

    assert_received {:site_inspector_called, "https://example.com", []}
  end
end
