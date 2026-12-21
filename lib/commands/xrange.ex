defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @impl true
  def execute(client, [key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)
    IO.inspect(start_id)
    IO.inspect(stop_id)
    IO.inspect(Stream.convert_id_to_number(start_id))
    IO.inspect(Stream.convert_id_to_number(stop_id))
    IO.inspect(RedisCache.get_between_range(cache_id, "", ""))
  end
end
