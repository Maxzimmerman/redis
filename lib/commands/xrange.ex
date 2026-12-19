defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @impl true
  def execute(client, params, cache_id) do
    IO.inspect(params)
    IO.inspect(RedisCache.get_between_range(cache_id, "", ""))
  end
end
