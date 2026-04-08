defmodule AutopublishAi.TestSupport.LiveViewEventCoverageTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.TestSupport.LiveViewEventCoverage

  test "declared_events_from_source/1 keeps literal event names and ignores dynamic heads" do
    source = """
    defmodule SampleLive do
      def handle_event("save", _params, socket), do: {:noreply, socket}

      def handle_event(event, _params, socket) when event in ["draft", "publish"],
        do: {:noreply, socket}

      def handle_event("remove", _params, socket) when is_map(_params),
        do: {:noreply, socket}
    end
    """

    assert LiveViewEventCoverage.declared_events_from_source(source) ==
             MapSet.new([
               {SampleLive, "save"},
               {SampleLive, "remove"}
             ])
  end

  test "declared_events_from_source/1 handles multiple modules in one file" do
    source = """
    defmodule ParentLive do
      def handle_event("open", _params, socket), do: {:noreply, socket}

      defmodule NestedLive do
        def handle_event("close", _params, socket), do: {:noreply, socket}
      end
    end
    """

    assert LiveViewEventCoverage.declared_events_from_source(source) ==
             MapSet.new([
               {ParentLive, "open"},
               {ParentLive.NestedLive, "close"}
             ])
  end

  test "declared_events_from_file/1 reads event declarations from disk" do
    path =
      Path.join(
        System.tmp_dir!(),
        "live-view-event-coverage-#{System.unique_integer([:positive])}.ex"
      )

    File.write!(
      path,
      """
      defmodule FileSampleLive do
        def handle_event("save", _params, socket), do: {:noreply, socket}
        def handle_event("discard", _params, socket), do: {:noreply, socket}
      end
      """
    )

    on_exit(fn -> File.rm(path) end)

    assert LiveViewEventCoverage.declared_events_from_file(path) |> MapSet.new() ==
             MapSet.new([
               {FileSampleLive, "discard"},
               {FileSampleLive, "save"}
             ])
  end

  test "executed_events/0 records traced handle_event calls and ignores unrelated messages" do
    server = Process.whereis(LiveViewEventCoverage)

    send(server, {:trace, self(), :call, {RecordedLive, :handle_event, ["save", %{}, %{}]}})
    send(server, :ignore_me)

    assert MapSet.member?(LiveViewEventCoverage.executed_events(), {RecordedLive, "save"})
  end
end
