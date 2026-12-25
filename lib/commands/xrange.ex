defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(_client, [key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)

    case StreamCache.get_between_range(cache_id, key, start_id, stop_id) do
      :not_in ->
        IO.puts("not in")

      entries ->
        IO.inspect(entries)
    end
  end
end
