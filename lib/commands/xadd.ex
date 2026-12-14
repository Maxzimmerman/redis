defmodule Commands.XADD do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @default_id "0-0"
  @error "ERR The ID specified in XADD is equal or smaller than the target stream top item"
  @is_default_error "ERR The ID specified in XADD must be greater than 0-0"

  @impl true
  def execute(client, [key, id | fields], cache_pid) do
    with _ <- throw_if_id_default(client, id),
         prev_id = get_prev(cache_pid),
         {:ok, validated_id} <- validate_id(cache_pid, id, prev_id, client) do
      IO.inspect(validated_id, label: "validated id")
      transform_and_add_to_cache(fields, validated_id, key, cache_pid)
      :gen_tcp.send(client, "$#{byte_size(validated_id)}\r\n#{validated_id}\r\n")
    end
  end

  defp transform_and_add_to_cache(fields, id, key, cache_pid) do
    updated_fields =
      fields
      |> Enum.chunk_every(2)
      |> Map.new(fn [k, v] -> {k, v} end)

    stream = %Stream{id: id, fields: updated_fields}

    RedisCache.set(cache_pid, %{key => stream})
  end

  defp get_prev(cache_pid) do
    case RedisCache.get_most_recent(cache_pid) do
      :empty ->
        @default_id

      stream ->
        Stream.get_stream_id(stream)
    end
  end

  defp validate_id(cache_pid, current_id, prev_id, client) do
    id =
      if String.ends_with?(current_id, "*") do
        handle_auto_computed_id(cache_pid, current_id, prev_id, client)
      else
        id_higher_than_prev_or_throw(current_id, prev_id, client)
      end

    {:ok, id}
  end

  defp id_higher_than_prev_or_throw(full_current_id, prev_full_id, client) do
    {current_time_part, current_sequence_part} = convert_to_id(full_current_id)
    {prev_time_part, prev_sequence_part} = convert_to_id(prev_full_id)

    cond do
      current_time_part > prev_time_part ->
        full_current_id

      current_time_part == prev_time_part and current_sequence_part > prev_sequence_part ->
        full_current_id

      true ->
        :gen_tcp.send(
          client,
          "-#{@error}\r\n"
        )
    end
  end

  defp handle_auto_computed_id(cache_pid, id, prev_id, client) do
    {current_time_part, "*"} = convert_to_id(id)
    {_prev_time_part, prev_sequence_part} = convert_to_id(prev_id)

    IO.puts(prev_sequence_part)
    IO.inspect(RedisCache.key_in_cache?(cache_pid, current_time_part))

    cond do
      RedisCache.key_in_cache?(cache_pid, current_time_part) == false and
          current_time_part == 0 ->
        Integer.to_string(current_time_part) <> "-1"

      RedisCache.key_in_cache?(cache_pid, current_time_part) == false and
          current_time_part != 0 ->
        Integer.to_string(current_time_part) <> "-0"

      RedisCache.key_in_cache?(cache_pid, current_time_part) == true ->
        IO.inspect(prev_sequence_part)
        Integer.to_string(current_time_part) <> "-#{Integer.to_string(prev_sequence_part + 1)}"

      true ->
        :gen_tcp.send(
          client,
          "-#{@error}\r\n"
        )
    end
  end

  defp convert_to_id(full_id) do
    [time_part, sequence_part] = String.split(full_id, "-")

    if sequence_part == "*" do
      {String.to_integer(time_part), sequence_part}
    else
      {String.to_integer(time_part), String.to_integer(sequence_part)}
    end
  end

  defp throw_if_id_default(client, full_id) do
    if(full_id == @default_id) do
      :gen_tcp.send(
        client,
        "-#{@is_default_error}\r\n"
      )
    end
  end
end
