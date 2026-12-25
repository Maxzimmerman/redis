defmodule Commands.Type do
  @behaviour Commands.Behaviour

  require Logger

  alias RedisCache
  alias StreamCache

  def execute(client, [key], {redis_cache_pid, stream_cache_pid}) do
    Logger.info(client: client, message: key)

    type =
      case RedisCache.get(redis_cache_pid, key) do
        nil -> stream_type(stream_cache_pid, key)
        value when is_binary(value) -> "string"
        # Lists are stored as :queue tuples
        _queue -> "list"
      end

    :gen_tcp.send(client, "+#{type}\r\n")
  end

  defp stream_type(stream_cache_pid, key) do
    case StreamCache.get_most_recent(stream_cache_pid, key) do
      :empty -> "none"
      _entry -> "stream"
    end
  end
end
