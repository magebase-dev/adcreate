defmodule AutopublishAi.TestSupport.CoverageGate do
  @moduledoc false

  @spec assert_per_module_threshold!() :: :ok
  def assert_per_module_threshold! do
    case cover_results() do
      {[], []} ->
        :ok

      {results, modules} ->
        threshold = threshold()

        failures =
          results
          |> gather_coverage(modules)
          |> Enum.filter(fn {percentage, _module} -> percentage < threshold end)

        if failures == [] do
          :ok
        else
          formatted_failures =
            Enum.map_join(failures, "\n", fn failure ->
              {percentage, module} = failure
              "  * #{inspect(module)}: #{Float.round(percentage, 2)}%"
            end)

          raise "Per-module coverage threshold not met (minimum #{threshold}%):\n#{formatted_failures}"
        end
    end
  end

  @spec cover_results() :: {list(), [module()]}
  defp cover_results do
    if Process.whereis(:cover_server) do
      {:result, ok, _fail} = :erlang.apply(:cover, :analyse, [:coverage, :line])
      ignore = ignore_modules()
      modules = Enum.reject(:erlang.apply(:cover, :modules, []), &ignored?(&1, ignore))
      {ok, modules}
    else
      {[], []}
    end
  rescue
    _error -> {[], []}
  end

  @spec threshold() :: number()
  defp threshold do
    Mix.Project.config()
    |> Keyword.get(:test_coverage, [])
    |> Keyword.get(:summary, [])
    |> Keyword.get(:threshold, 0)
  end

  @spec ignore_modules() :: [module() | Regex.t()]
  defp ignore_modules do
    Mix.Project.config()
    |> Keyword.get(:test_coverage, [])
    |> Keyword.get(:ignore_modules, [])
  end

  @spec ignored?(module(), [module() | Regex.t()]) :: boolean()
  defp ignored?(module, ignore_modules) do
    ignore_modules
    |> Enum.any?(fn
      %Regex{} = regex -> Regex.match?(regex, inspect(module))
      ignored_module when is_atom(ignored_module) -> ignored_module == module
      _other -> false
    end)
  end

  @spec gather_coverage(list(), [module()]) :: [{float(), module()}]
  defp gather_coverage(results, keep) do
    keep_set = MapSet.new(keep)
    table = :ets.new(__MODULE__, [:set, :private])

    try do
      for {{module, line}, cov} <- results, module in keep_set, line != 0 do
        case cov do
          {1, 0} -> :ets.insert(table, {{module, line}, true})
          {0, 1} -> :ets.insert_new(table, {{module, line}, false})
        end
      end

      for module <- keep, do: {read_cover_results(table, module), module}
    after
      :ets.delete(table)
    end
  end

  @spec read_cover_results(reference(), module() | :_) :: float()
  defp read_cover_results(table, module) do
    covered = :ets.select_count(table, [{{{module, :_}, true}, [], [true]}])
    not_covered = :ets.select_count(table, [{{{module, :_}, false}, [], [true]}])
    percentage(covered, not_covered)
  end

  @spec percentage(non_neg_integer(), non_neg_integer()) :: float()
  defp percentage(0, 0), do: 100.0
  defp percentage(covered, not_covered), do: covered / (covered + not_covered) * 100
end
