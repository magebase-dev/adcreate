defmodule AutopublishAi.Cache.DistributedTest do
  use ExUnit.Case, async: true

  alias AutopublishAi.Cache.Distributed

  test "exposes a small self-describing wrapper surface" do
    assert Distributed.cache_name() == Distributed
    assert Distributed.cache_backend() == Nebulex.Adapters.Partitioned
    assert Distributed.otp_app() == :autopublish_ai
    assert Distributed.partitioned?() == true
  end
end
