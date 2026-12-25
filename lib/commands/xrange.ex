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
        :gen_tcp.send(client, "*0\r\n")
    end
  end

  defp build_array_resp(entries) do
    build(entries, "")
  end

  defp build([], acc), do: acc

  defp build([%Stream{id: id, fields: fields} | rest], acc) do
    element =
      "*2\r\n#{id}\r\n*#{Enum.count(fields)}\r\n#{Enum.map(fields, fn field -> "#{field}" end)}"

    build(rest, acc <> element)
  end
end
