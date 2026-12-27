defmodule Commands.XRead do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(client, ["streams", stream_key, entry_id] = params, cache_pid) do
    case StreamCache.get_in_stream(cache_pid, stream_key, entry_id) do
      :not_found ->
        IO.puts("not found")
        :gen_tcp.send(client, "*0\r\n")

      entries ->
        :gen_tcp.send(client, build_array_resp(entries))
    end
  end

  defp build_array_resp(entries) do
    {entries, l} = build(entries, "", 0)

    "*#{l}\r\n" <> entries
  end

  defp build([], acc, l), do: {acc, l}

  defp build([%Stream{id: id, fields: fields} | rest], acc, l) do
    field_keys = Map.keys(fields)

    element =
      "*2\r\n$#{byte_size(id)}\r\n#{id}\r\n*#{Enum.count(fields) * 2}\r\n#{Enum.map(field_keys, fn key -> "$#{byte_size(key)}\r\n#{key}\r\n$#{byte_size(Map.get(fields, key))}\r\n#{Map.get(fields, key)}\r\n" end)}"

    build(rest, acc <> element, l + 1)
  end
end
