defmodule Commands.XRange do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias StreamCache

  @impl true
  def execute(client, [key, start_id, stop_id] = params, cache_id) do
    IO.inspect(params)

    case StreamCache.get_between_range(cache_id, key, start_id, stop_id) do
      :not_in ->
        IO.puts("not in")
        :gen_tcp.send(client, "*0\r\n")

      entries ->
        IO.inspect(entries)
        IO.inspect(build_array_resp(entries))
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
      "*2\r\n$#{byte_size(id)}\r\n#{id}\r\n*#{Enum.count(fields)}\r\n#{Enum.map(field_keys, fn key -> "$#{byte_size(key)}\r\n#{key}\r\n$#{byte_size(byte_size(Map.get(fields, key)))}\r\n#{Map.get(fields, key)}\r\n" end)}"

    build(rest, acc <> element, l + 1)
  end
end
