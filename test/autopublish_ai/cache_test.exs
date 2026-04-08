defmodule AutopublishAi.CacheTest do
  use ExUnit.Case, async: false

  alias AutopublishAi.Cache
  alias AutopublishAi.Cache.Distributed
  alias AutopublishAi.Cache.Invalidator

  setup do
    Cache.reset_local(:public)
    Cache.reset_local(:live_view)
    Cache.reset_local(:job)
    Cache.reset_distributed()
    :ok
  end

  test "fetch_local/4 caches node-local values behind the public cache bucket" do
    cache_key = {:cache_test, :local, System.unique_integer([:positive])}
    counter = start_supervised!({Agent, fn -> 0 end})

    first =
      Cache.fetch_local(:public, cache_key, :timer.minutes(5), fn ->
        Agent.update(counter, &(&1 + 1))
        %{value: "cached"}
      end)

    second =
      Cache.fetch_local(:public, cache_key, :timer.minutes(5), fn ->
        Agent.update(counter, &(&1 + 1))
        %{value: "stale"}
      end)

    assert first == %{value: "cached"}
    assert second == %{value: "cached"}
    assert Agent.get(counter, & &1) == 1
  end

  test "fetch_layered/4 warms local cache from the distributed tier after a local eviction" do
    cache_key = {:cache_test, :layered, System.unique_integer([:positive])}
    counter = start_supervised!({Agent, fn -> 0 end})

    assert %{value: "distributed"} =
             Cache.fetch_layered(cache_key, :timer.minutes(1), :timer.minutes(10), fn ->
               Agent.update(counter, &(&1 + 1))
               %{value: "distributed"}
             end)

    assert :ok = Cache.delete_local(:public, cache_key)

    assert %{value: "distributed"} =
             Cache.fetch_layered(cache_key, :timer.minutes(1), :timer.minutes(10), fn ->
               Agent.update(counter, &(&1 + 1))
               %{value: "origin"}
             end)

    assert Agent.get(counter, & &1) == 1
  end

  test "invalidate/1 clears both local and distributed entries for a site scope" do
    site_id = "site-#{System.unique_integer([:positive])}"
    cache_key = {:theme_preview, site_id, :home}

    assert :ok = Cache.put_local(:public, cache_key, %{title: "preview"}, :timer.minutes(5))
    assert :ok = Cache.put_distributed(cache_key, %{title: "preview"}, :timer.minutes(10))

    assert :ok = Cache.invalidate({:site, site_id})

    assert Cache.get_local(:public, cache_key) == nil
    assert Cache.get_distributed(cache_key) == nil
  end

  test "distributed wrapper and invalidator handle cache invalidation messages" do
    site_id = "site-#{System.unique_integer([:positive])}"
    preview_key = {:theme_preview, site_id, :home}
    counter_key = {:cache_counter, site_id}

    assert :ok = Cache.put_distributed(preview_key, %{title: "preview"}, :timer.minutes(5))
    assert Cache.get_distributed(preview_key) == %{title: "preview"}

    assert Distributed.incr!(counter_key, 2, ttl: :timer.minutes(5)) == 2
    assert :ok = Distributed.delete!(counter_key)
    assert Distributed.get!(counter_key) == nil

    assert :ok = Cache.put_local(:public, preview_key, %{title: "preview"}, :timer.minutes(5))

    assert {:noreply, %{}} = Invalidator.handle_info({:cache_invalidate, {:site, site_id}}, %{})
    assert Cache.get_local(:public, preview_key) == nil
    assert Cache.get_distributed(preview_key) == nil

    assert {:noreply, %{seen: true}} = Invalidator.handle_info(:ignore_me, %{seen: true})
  end
end
