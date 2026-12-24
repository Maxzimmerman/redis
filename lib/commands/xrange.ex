defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @impl true
  def execute(_client, [_key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)
    {start_time, start_sequence} = Stream.convert_id_to_number(start_id)
    {stop_time, stop_sequence} = Stream.convert_id_to_number(stop_id)
    IO.inspect(RedisCache.get_between_range(cache_id, start_id, stop_id))
  end
end
