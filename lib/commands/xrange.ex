defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(_client, [_key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)
    {_start_time, _start_sequence} = Stream.convert_id_to_number(start_id)
    {_stop_time, _stop_sequence} = Stream.convert_id_to_number(stop_id)
    IO.inspect(StreamCache.get_between_range(cache_id, start_id, stop_id))
  end
end
