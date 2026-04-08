defmodule AutopublishAi.Cache do
  @moduledoc """
  Layered cache supervisor and facade for public, LiveView, and job workloads.

  Cachex provides node-local near-cache buckets. A Nebulex partitioned cache is
  used for cluster-aware hot keys and counters.
  """

  use Supervisor

  import Cachex.Spec

  alias AutopublishAi.Cache.Distributed
  alias AutopublishAi.Cache.Invalidator

  @cache_topic "cache:invalidate"
  @wrapped_prefix :cached

  @local_buckets %{
    public: :autopublish_ai_public_cache,
    live_view: :autopublish_ai_live_view_cache,
    job: :autopublish_ai_job_cache
  }

  @type bucket :: :public | :live_view | :job
  @type invalidate_scope ::
          {:public, atom() | String.t()}
          | {:site, String.t()}
          | {:workspace, String.t()}
          | :all_public
          | :sitemap

  @spec start_link(term()) :: Supervisor.on_start()
  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  @spec init(term()) :: {:ok, {Supervisor.sup_flags(), [Supervisor.child_spec()]}}
  def init(_arg) do
    children = [
      cachex_child_spec(:public),
      cachex_child_spec(:live_view),
      cachex_child_spec(:job),
      Distributed,
      Invalidator
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end

  @spec topic() :: String.t()
  def topic, do: @cache_topic

  @spec fetch(term(), pos_integer(), (-> any())) :: any()
  def fetch(key, ttl_ms, fun) when is_integer(ttl_ms) and ttl_ms > 0 and is_function(fun, 0) do
    fetch_local(:public, key, ttl_ms, fun)
  end

  @spec fetch_local(bucket(), term(), pos_integer(), (-> any())) :: any()
  def fetch_local(bucket, key, ttl_ms, fun)
      when bucket in [:public, :live_view, :job] and is_integer(ttl_ms) and ttl_ms > 0 and
             is_function(fun, 0) do
    case get_local(bucket, key) do
      nil ->
        emit_operation(:local, bucket, :miss, key)
        value = fun.()
        :ok = put_local(bucket, key, value, ttl_ms)
        value

      value ->
        emit_operation(:local, bucket, :hit, key)
        value
    end
  end

  @spec fetch_layered(term(), pos_integer(), pos_integer(), (-> any())) :: any()
  def fetch_layered(key, local_ttl_ms, distributed_ttl_ms, fun)
      when is_integer(local_ttl_ms) and local_ttl_ms > 0 and is_integer(distributed_ttl_ms) and
             distributed_ttl_ms > 0 and is_function(fun, 0) do
    fetch_layered(:public, key, local_ttl_ms, distributed_ttl_ms, fun)
  end

  @spec fetch_layered(bucket(), term(), pos_integer(), pos_integer(), (-> any())) :: any()
  def fetch_layered(bucket, key, local_ttl_ms, distributed_ttl_ms, fun)
      when bucket in [:public, :live_view, :job] and is_integer(local_ttl_ms) and
             local_ttl_ms > 0 and is_integer(distributed_ttl_ms) and distributed_ttl_ms > 0 and
             is_function(fun, 0) do
    case get_local(bucket, key) do
      nil ->
        emit_operation(:local, bucket, :miss, key)

        case get_distributed(key) do
          nil ->
            emit_operation(:distributed, bucket, :miss, key)
            value = fun.()
            :ok = put_local(bucket, key, value, local_ttl_ms)
            :ok = put_distributed(key, value, distributed_ttl_ms)
            value

          value ->
            emit_operation(:distributed, bucket, :hit, key)
            :ok = put_local(bucket, key, value, local_ttl_ms)
            value
        end

      value ->
        emit_operation(:local, bucket, :hit, key)
        value
    end
  end

  @spec get_local(bucket(), term()) :: any() | nil
  def get_local(bucket, key) when bucket in [:public, :live_view, :job] do
    case Cachex.get(cache_name(bucket), key) do
      {:ok, {@wrapped_prefix, value}} -> value
      {:ok, nil} -> nil
      {:error, reason} -> raise "local cache read failed for #{inspect(key)}: #{inspect(reason)}"
    end
  end

  @spec put(term(), any(), pos_integer()) :: :ok
  def put(key, value, ttl_ms) when is_integer(ttl_ms) and ttl_ms > 0 do
    put_local(:public, key, value, ttl_ms)
  end

  @spec put_local(bucket(), term(), any(), pos_integer()) :: :ok
  def put_local(bucket, key, value, ttl_ms)
      when bucket in [:public, :live_view, :job] and is_integer(ttl_ms) and ttl_ms > 0 do
    case Cachex.put(cache_name(bucket), key, wrapped(value), expire: ttl_ms) do
      {:ok, true} ->
        maybe_prune_local(bucket)
        emit_operation(:local, bucket, :write, key)
        :ok

      {:error, reason} ->
        raise "local cache write failed for #{inspect(key)}: #{inspect(reason)}"
    end
  end

  @spec delete(term()) :: :ok
  def delete(key) do
    :ok = delete_local(:public, key)
    :ok = delete_distributed(key)
    :ok
  end

  @spec delete_local(bucket(), term()) :: :ok
  def delete_local(bucket, key) when bucket in [:public, :live_view, :job] do
    case Cachex.del(cache_name(bucket), key) do
      {:ok, true} ->
        :ok

      {:error, reason} ->
        raise "local cache delete failed for #{inspect(key)}: #{inspect(reason)}"
    end
  end

  @spec reset_local(bucket()) :: :ok
  def reset_local(bucket) when bucket in [:public, :live_view, :job] do
    case Cachex.clear(cache_name(bucket)) do
      {:ok, _count} ->
        :ok

      {:error, reason} ->
        raise "local cache reset failed for #{inspect(bucket)}: #{inspect(reason)}"
    end
  end

  @spec get_distributed(term()) :: any() | nil
  def get_distributed(key) do
    case Distributed.get!(key) do
      {@wrapped_prefix, value} -> value
      nil -> nil
    end
  end

  @spec put_distributed(term(), any(), pos_integer()) :: :ok
  def put_distributed(key, value, ttl_ms) when is_integer(ttl_ms) and ttl_ms > 0 do
    :ok = Distributed.put!(key, wrapped(value), ttl: ttl_ms)
    :ok = register_distributed_key(key)
    emit_operation(:distributed, :public, :write, key)
    :ok
  end

  @spec delete_distributed(term()) :: :ok
  def delete_distributed(key) do
    :ok = Distributed.delete!(key)
    :ok
  end

  @spec reset_distributed() :: :ok
  def reset_distributed do
    _ = Distributed.delete_all!()
    :ok
  end

  @spec incr_distributed(term(), integer(), pos_integer()) :: integer()
  def incr_distributed(key, amount, ttl_ms)
      when is_integer(amount) and amount != 0 and is_integer(ttl_ms) and ttl_ms > 0 do
    value = Distributed.incr!(key, amount, ttl: ttl_ms)
    :ok = register_distributed_key(key)
    emit_operation(:distributed, :job, :write, key)
    value
  end

  @spec invalidate(invalidate_scope()) :: :ok
  def invalidate(scope) do
    :ok = apply_invalidation(scope)

    :ok =
      Phoenix.PubSub.broadcast_from(
        AutopublishAi.PubSub,
        self(),
        topic(),
        {:cache_invalidate, scope}
      )

    :ok
  end

  @spec handle_remote_invalidation(invalidate_scope()) :: :ok
  def handle_remote_invalidation(scope) do
    apply_invalidation(scope)
  end

  @spec emit_stats() :: :ok
  def emit_stats do
    Enum.each(@local_buckets, fn {bucket, name} ->
      case Cachex.stats(name) do
        {:ok, stats} ->
          {:ok, size} = Cachex.size(name, expired: false)

          :telemetry.execute(
            [:autopublish_ai, :cache, :stats],
            %{
              hits: Map.get(stats, :hits, 0),
              misses: Map.get(stats, :misses, 0),
              writes: Map.get(stats, :writes, 0),
              evictions: Map.get(stats, :evictions, 0),
              expirations: Map.get(stats, :expirations, 0),
              size: size
            },
            %{layer: :local, bucket: bucket}
          )

        {:error, :stats_disabled} ->
          raise "cache stats hook is disabled for #{inspect(name)}"

        {:error, reason} ->
          raise "cache stats read failed for #{inspect(name)}: #{inspect(reason)}"
      end
    end)

    :ok
  end

  @spec cache_name(bucket()) :: atom()
  def cache_name(bucket), do: Map.fetch!(@local_buckets, bucket)

  @spec cachex_child_spec(bucket()) :: Supervisor.child_spec()
  defp cachex_child_spec(bucket) do
    name = cache_name(bucket)
    default_ttl = local_default_ttl(bucket)

    %{
      id: name,
      start: {Cachex, :start_link, [name, cachex_options(name, default_ttl)]}
    }
  end

  @spec cachex_options(atom(), pos_integer()) :: keyword()
  defp cachex_options(name, default_ttl) do
    [
      compressed: true,
      hooks: [hook(module: Cachex.Stats, name: stats_hook_name(name))],
      expiration:
        expiration(
          default: default_ttl,
          interval: max(div(default_ttl, 2), :timer.seconds(30)),
          lazy: true
        )
    ]
  end

  @spec stats_hook_name(atom()) :: atom()
  defp stats_hook_name(:autopublish_ai_public_cache), do: :autopublish_ai_public_cache_stats
  defp stats_hook_name(:autopublish_ai_live_view_cache), do: :autopublish_ai_live_view_cache_stats
  defp stats_hook_name(:autopublish_ai_job_cache), do: :autopublish_ai_job_cache_stats

  @spec maybe_prune_local(bucket()) :: :ok
  defp maybe_prune_local(bucket) do
    {:ok, size} = Cachex.size(cache_name(bucket), expired: false)
    limit = local_limit(bucket)

    if size > limit do
      case Cachex.prune(cache_name(bucket), limit, reclaim: 0.1) do
        {:ok, true} ->
          :ok

        {:error, reason} ->
          raise "local cache prune failed for #{inspect(bucket)}: #{inspect(reason)}"
      end
    else
      :ok
    end
  end

  @spec wrapped(any()) :: tuple()
  defp wrapped(value), do: {@wrapped_prefix, value}

  @spec emit_operation(atom(), bucket(), atom(), term()) :: :ok
  defp emit_operation(layer, bucket, outcome, key) do
    :telemetry.execute(
      [:autopublish_ai, :cache, :operation],
      %{count: 1},
      %{layer: layer, bucket: bucket, outcome: outcome, key_space: key_space(key)}
    )

    :ok
  end

  @spec key_space(term()) :: String.t()
  defp key_space({namespace, _, _, _}) when is_atom(namespace), do: Atom.to_string(namespace)
  defp key_space({namespace, _, _}) when is_atom(namespace), do: Atom.to_string(namespace)
  defp key_space({namespace, _}) when is_atom(namespace), do: Atom.to_string(namespace)
  defp key_space(namespace) when is_atom(namespace), do: Atom.to_string(namespace)
  defp key_space(_key), do: "other"

  @spec apply_invalidation(invalidate_scope()) :: :ok
  defp apply_invalidation(scope) do
    invalidate_local_scope(scope)
    invalidate_distributed_scope(scope)
    emit_operation(:local, :public, :invalidate, scope)
    :ok
  end

  @spec invalidate_local_scope(invalidate_scope()) :: :ok
  defp invalidate_local_scope(scope) do
    Enum.each(@local_buckets, fn {_bucket, name} ->
      case Cachex.keys(name) do
        {:ok, keys} ->
          Enum.each(keys, fn key ->
            if key_matches_scope?(key, scope) do
              case Cachex.del(name, key) do
                {:ok, true} ->
                  :ok

                {:error, reason} ->
                  raise "local cache delete failed for #{inspect(key)}: #{inspect(reason)}"
              end
            end
          end)

        {:error, reason} ->
          raise "local cache key scan failed for #{inspect(name)}: #{inspect(reason)}"
      end
    end)

    :ok
  end

  @spec invalidate_distributed_scope(invalidate_scope()) :: :ok
  defp invalidate_distributed_scope(scope) do
    registry_key = distributed_registry_key(scope)

    case Distributed.get!(registry_key) do
      nil ->
        :ok

      %MapSet{} = keys ->
        Enum.each(keys, fn key ->
          :ok = Distributed.delete!(key)
        end)

        :ok = Distributed.delete!(registry_key)
    end
  end

  @spec register_distributed_key(term()) :: :ok
  defp register_distributed_key(key) do
    ttl_ms = distributed_registry_ttl()

    Enum.each(key_scopes(key), fn scope ->
      registry_key = distributed_registry_key(scope)
      current_keys = Distributed.get!(registry_key) || MapSet.new()
      :ok = Distributed.put!(registry_key, MapSet.put(current_keys, key), ttl: ttl_ms)
    end)

    :ok
  end

  @spec distributed_registry_key(invalidate_scope()) :: tuple()
  defp distributed_registry_key(scope), do: {:cache_registry, scope}

  @spec key_matches_scope?(term(), invalidate_scope()) :: boolean()
  defp key_matches_scope?(key, scope), do: scope in key_scopes(key)

  @spec key_scopes(term()) :: [invalidate_scope()]
  defp key_scopes({:site_with_theme, site_id}) when is_binary(site_id), do: [{:site, site_id}]

  defp key_scopes({:published_articles, site_id, _limit}) when is_binary(site_id),
    do: [{:site, site_id}, :sitemap]

  defp key_scopes({:theme_preview, site_id, _page}) when is_binary(site_id),
    do: [{:site, site_id}]

  defp key_scopes({:analytics_summary, workspace_id, site_id})
       when is_binary(workspace_id) and is_binary(site_id),
       do: [{:workspace, workspace_id}, {:site, site_id}]

  defp key_scopes({:overview_counts, workspace_id}) when is_binary(workspace_id),
    do: [{:workspace, workspace_id}]

  defp key_scopes({:visibility_result, workspace_id, site_id})
       when is_binary(workspace_id) and is_binary(site_id),
       do: [{:workspace, workspace_id}, {:site, site_id}]

  defp key_scopes({:site_inspector_result, workspace_id, site_id})
       when is_binary(workspace_id) and is_binary(site_id),
       do: [{:workspace, workspace_id}, {:site, site_id}]

  defp key_scopes({:gsc_properties, site_id}) when is_binary(site_id), do: [{:site, site_id}]

  defp key_scopes({:public_page, page_key, _host, _path}) when is_atom(page_key),
    do: [{:public, page_key}, :all_public]

  defp key_scopes({:sitemap_xml}), do: [:sitemap, :all_public]

  defp key_scopes(_key), do: []

  @spec local_default_ttl(bucket()) :: pos_integer()
  defp local_default_ttl(:public),
    do: Application.fetch_env!(:autopublish_ai, :cache)[:public_local_ttl_ms]

  defp local_default_ttl(:live_view),
    do: Application.fetch_env!(:autopublish_ai, :cache)[:live_view_local_ttl_ms]

  defp local_default_ttl(:job),
    do: Application.fetch_env!(:autopublish_ai, :cache)[:job_local_ttl_ms]

  @spec local_limit(bucket()) :: pos_integer()
  defp local_limit(:public),
    do: Application.fetch_env!(:autopublish_ai, :cache)[:public_local_limit]

  defp local_limit(:live_view),
    do: Application.fetch_env!(:autopublish_ai, :cache)[:live_view_local_limit]

  defp local_limit(:job), do: Application.fetch_env!(:autopublish_ai, :cache)[:job_local_limit]

  @spec distributed_registry_ttl() :: pos_integer()
  defp distributed_registry_ttl do
    Application.fetch_env!(:autopublish_ai, :cache)[:distributed_registry_ttl_ms]
  end
end
