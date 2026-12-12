defmodule Commands.XADD do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @default_prev_id "0-0"
  @error "ERR The ID specified in XADD is equal or smaller than the target stream top item"

  @impl true
  def execute(client, [key, id | fields], cache_pid) do
    prev_id = get_prev(cache_pid)

    if id_higher_than_prev?(id, prev_id) == false do
      :gen_tcp.send(
        client,
        "-#{@error}\r\n"
      )
    end

    IO.inspect(id_higher_than_prev?(id, prev_id), label: "result")

    updated_fields =
      fields
      |> Enum.chunk_every(2)
      |> Map.new(fn [k, v] -> {k, v} end)

    stream = %Stream{id: id, fields: updated_fields}

    IO.inspect(stream)

    RedisCache.set(cache_pid, %{key => stream})

    :gen_tcp.send(client, "$#{byte_size(id)}\r\n#{id}\r\n")
  end

  defp get_prev(cache_pid) do
    case RedisCache.get_most_recent(cache_pid) do
      :empty ->
        @default_prev_id

      stream ->
        Stream.get_stream_id(stream)
    end
  end

  defp id_higher_than_prev?(full_current_id, prev_full_id) do
    {current_time_part, current_sequence_part} = convert_to_id(full_current_id)
    {prev_time_part, prev_sequence_part} = convert_to_id(prev_full_id)

    cond do
      current_time_part > prev_time_part ->
        true

      current_time_part == prev_time_part and current_sequence_part > prev_sequence_part ->
        true

      true ->
        false
    end
  end

  # defp construct_id(id) do
  #  [_first, _second] = String.split(id, "-")
  #  "#{System.system_time(:millisecond)}-#{id}"
  # end

  defp convert_to_id(full_id) do
    [time_part, sequence_part] = String.split(full_id, "-")
    {String.to_integer(time_part), String.to_integer(sequence_part)}
  end
end
