defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(_client, [key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)
    IO.inspect(StreamCache.get_between_range(cache_id, key, start_id, stop_id))
  end
end
