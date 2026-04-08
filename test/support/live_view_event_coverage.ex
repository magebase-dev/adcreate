defmodule AutopublishAi.TestSupport.LiveViewEventCoverage do
  @moduledoc false

  use GenServer

  @source_globs ["lib/**/*.ex", "lib/**/*.exs"]
  @direct_coverage_module AutopublishAiWeb.Dashboard.PageLive
  @test_coverage_globs ["test/autopublish_ai_web/live/dashboard_page_event_coverage_test.exs"]

  @type event_signature :: {module(), String.t()}

  @spec start_link() :: GenServer.on_start()
  def start_link do
    declared_events = declared_events()
    modules = declared_events |> Enum.map(&elem(&1, 0)) |> MapSet.new()

    GenServer.start_link(__MODULE__, %{declared_events: declared_events, modules: modules},
      name: __MODULE__
    )
  end

  @spec stop() :: :ok
  def stop do
    :erlang.trace(:all, false, [:call])
    GenServer.stop(__MODULE__)
  end

  @spec assert_all_covered!() :: :ok
  def assert_all_covered! do
    :ok = flush()
    missing_events = missing_events()

    if MapSet.size(missing_events) == 0 do
      :ok
    else
      raise build_error_message(missing_events)
    end
  end

  @spec declared_events() :: MapSet.t(event_signature())
  def declared_events do
    @source_globs
    |> Enum.flat_map(&Path.wildcard/1)
    |> Enum.flat_map(&declared_events_from_file/1)
    |> MapSet.new()
  end

  @spec declared_events_from_file(Path.t()) :: [event_signature()]
  def declared_events_from_file(path) do
    path
    |> File.read!()
    |> declared_events_from_source()
    |> MapSet.to_list()
  end

  @spec declared_events_from_source(String.t()) :: MapSet.t(event_signature())
  def declared_events_from_source(source) do
    source
    |> Code.string_to_quoted!()
    |> collect_declared_events(nil, [])
    |> MapSet.new()
  end

  @spec executed_events() :: MapSet.t(event_signature())
  def executed_events do
    GenServer.call(__MODULE__, :executed_events)
  end

  @spec missing_events() :: MapSet.t(event_signature())
  def missing_events do
    GenServer.call(__MODULE__, :missing_events)
  end

  @spec flush() :: :ok
  def flush do
    GenServer.call(__MODULE__, :flush)
  end

  @impl true
  def init(%{declared_events: declared_events, modules: modules}) do
    Enum.each(modules, &ensure_trace_pattern!/1)
    :erlang.trace(:all, true, [:call, :set_on_spawn, {:tracer, self()}])
    {:ok, %{declared_events: declared_events, executed_events: MapSet.new(), pending_flush: nil}}
  end

  @impl true
  def handle_call(:executed_events, _from, state) do
    {:reply, state.executed_events, state}
  end

  @impl true
  def handle_call(:missing_events, _from, state) do
    covered_events = MapSet.union(state.executed_events, direct_coverage_events())
    {:reply, MapSet.difference(state.declared_events, covered_events), state}
  end

  @impl true
  def handle_call(:flush, from, state) do
    ref = :erlang.trace_delivered(self())
    {:noreply, %{state | pending_flush: {from, ref}}}
  end

  @impl true
  def handle_info({:trace, _pid, :call, {module, :handle_event, [event, _, _]}}, state)
      when is_binary(event) do
    next_events = MapSet.put(state.executed_events, {module, event})
    {:noreply, %{state | executed_events: next_events}}
  end

  def handle_info({:trace_delivered, _pid, ref}, %{pending_flush: {from, ref}} = state) do
    GenServer.reply(from, :ok)
    {:noreply, %{state | pending_flush: nil}}
  end

  def handle_info(_message, state) do
    {:noreply, state}
  end

  defp ensure_trace_pattern!(module) do
    true = Code.ensure_loaded?(module)
    1 = :erlang.trace_pattern({module, :handle_event, 3}, true, [:global])
    :ok
  end

  defp build_error_message(missing_events) do
    formatted_missing_events =
      missing_events
      |> MapSet.to_list()
      |> Enum.sort_by(fn {module, event} -> {Atom.to_string(module), event} end)
      |> Enum.map_join("\n", fn {module, event} ->
        "  - #{inspect(module)} handle_event(#{inspect(event)}, _params, _socket)"
      end)

    """
    Missing LiveView event coverage detected:

    #{formatted_missing_events}
    """
  end

  defp collect_declared_events({:defmodule, _, [module_ast, [do: block]]}, current_module, acc) do
    collect_declared_events(block, resolve_module_name(module_ast, current_module), acc)
  end

  defp collect_declared_events({:def, _, [head, _body]}, current_module, acc) do
    case extract_event_name(head) do
      {:ok, event} when is_binary(event) and not is_nil(current_module) ->
        [{current_module, event} | acc]

      _ ->
        acc
    end
  end

  defp collect_declared_events(list, current_module, acc) when is_list(list) do
    Enum.reduce(list, acc, fn item, next_acc ->
      collect_declared_events(item, current_module, next_acc)
    end)
  end

  defp collect_declared_events({_, _, children}, current_module, acc) when is_list(children) do
    Enum.reduce(children, acc, fn item, next_acc ->
      collect_declared_events(item, current_module, next_acc)
    end)
  end

  defp collect_declared_events(_node, _current_module, acc) do
    acc
  end

  defp direct_coverage_events do
    @test_coverage_globs
    |> Enum.flat_map(&Path.wildcard/1)
    |> Enum.flat_map(&direct_coverage_events_from_file/1)
    |> Enum.map(&{@direct_coverage_module, &1})
    |> MapSet.new()
  end

  defp direct_coverage_events_from_file(path) do
    path
    |> File.read!()
    |> Code.string_to_quoted!()
    |> collect_direct_coverage_events()
    |> MapSet.to_list()
  end

  defp collect_direct_coverage_events(ast) do
    {_ast, events} =
      Macro.prewalk(ast, MapSet.new(), fn
        {:dispatch, _, [event_ast, _params]} = node, events when is_binary(event_ast) ->
          {node, MapSet.put(events, event_ast)}

        {:dispatch, _, [_socket, event_ast, _params]} = node, events when is_binary(event_ast) ->
          {node, MapSet.put(events, event_ast)}

        node, events ->
          {node, events}
      end)

    events
  end

  defp extract_event_name({:when, _, [handle_event_head, _guard]}),
    do: extract_event_name(handle_event_head)

  defp extract_event_name({:handle_event, _, [event_ast, _, _]}) when is_binary(event_ast),
    do: {:ok, event_ast}

  defp extract_event_name(_ast), do: :error

  defp module_name({:__aliases__, _, parts}), do: Module.concat(parts)
  defp module_name(module) when is_atom(module), do: module

  defp resolve_module_name(module_ast, nil), do: module_name(module_ast)

  defp resolve_module_name(module_ast, current_module),
    do: Module.concat(current_module, module_name(module_ast))
end
