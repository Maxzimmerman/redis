defmodule Commands.XRead do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(client, [key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)
  end
end
