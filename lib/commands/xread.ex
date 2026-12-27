defmodule Commands.XRead do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(client, ["streams", stream_key, entry_id] = params, cache_pid) do
    IO.inspect(StreamCache.get_in_stream(cache_pid, stream_key, entry_id), label: "RES")
    IO.inspect(params)
  end
end
