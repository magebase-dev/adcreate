defmodule AutopublishAiWeb.EndpointWatcherConfigTest do
  use ExUnit.Case, async: true

  @dev_config_path Path.expand("../../config/dev.exs", __DIR__)

  test "knowledge center watcher uses a Phoenix.Endpoint.Watcher tuple" do
    dev_config = File.read!(@dev_config_path)

    assert dev_config =~
             ~r/watchers:\s+\[\s*\{\s*System\.find_executable\("npm"\)\s+\|\|\s+raise\("Expected npm to be available for the knowledge center watcher"\),\s+\[\s+"run",\s+"dev",\s+"--",\s+"--port",\s+"4100",\s+cd:\s+"infra\/cloudflare\/knowledge-center"\s+\]\s*\}\s*\]/s

    refute dev_config =~
             ~r/watchers:\s+\[\s*knowledge_center:\s+\[/s
  end
end
