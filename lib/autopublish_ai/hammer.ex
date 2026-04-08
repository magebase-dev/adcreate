defmodule AutopublishAi.Hammer do
  @moduledoc "Hammer ETS-backed rate limiter for AshRateLimiter."

  use Hammer, backend: :ets
end
