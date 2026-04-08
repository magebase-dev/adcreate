ExUnit.start()
{:ok, _} = Application.ensure_all_started(:double)

case AshStorage.Service.Test.start() do
  :ok -> :ok
  {:ok, _pid} -> :ok
  {:error, {:already_started, _pid}} -> :ok
end

Ecto.Adapters.SQL.Sandbox.mode(AutopublishAi.Repo, :manual)

{:ok, _coverage_tracer} = AutopublishAi.TestSupport.LiveViewEventCoverage.start_link()

ExUnit.after_suite(fn _results ->
  try do
    AutopublishAi.TestSupport.LiveViewEventCoverage.assert_all_covered!()
    AutopublishAi.TestSupport.CoverageGate.assert_per_module_threshold!()

    if function_exported?(:cover, :export, 2) do
      :ok =
        :cover.export(
          String.to_charlist(Path.expand("cover/autopublish_ai.coverdata", File.cwd!())),
          :_
        )
    end
  after
    AutopublishAi.TestSupport.LiveViewEventCoverage.stop()
  end
end)
