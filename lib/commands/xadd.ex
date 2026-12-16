defmodule Commands.XADD do
  @behaviour Commands.Behaviour

  alias Caches.Types.Stream
  alias RedisCache

  @default_id "0-0"
  @error "ERR The ID specified in XADD is equal or smaller than the target stream top item"
  @is_default_error "ERR The ID specified in XADD must be greater than 0-0"

  @impl true
  def execute(client, [key, "*" | fields], cache_pid) do
    IO.puts("right")
    prev_id = get_prev(cache_pid)

    current_id = construct_fully_auto_id(cache_pid, prev_id)

    transform_and_add_to_cache(fields, current_id, key, cache_pid)
    :gen_tcp.send(client, "$#{byte_size(current_id)}\r\n#{current_id}\r\n")
  end

  defp construct_fully_auto_id(cache_pid, prev_id) do
    current_id = System.os_time(:millisecond)
    str_current_time_part = Integer.to_string(current_id)
    IO.inspect(current_id)

    if RedisCache.key_in_cache?(cache_pid, str_current_time_part) do
      str_current_time_part <> "-" <> Integer.to_string(prev_id + 1)
    else
      str_current_time_part <> "-" <> "0"
    end
  end

  @impl true
  def execute(client, [key, id | fields] = input, cache_pid) do
    prev_id = get_prev(cache_pid)

    case validate_id(cache_pid, id, prev_id) do
      {:ok, validated_id} ->
        transform_and_add_to_cache(fields, validated_id, key, cache_pid)
        :gen_tcp.send(client, "$#{byte_size(validated_id)}\r\n#{validated_id}\r\n")

      {:error, message} ->
        :gen_tcp.send(client, "-#{message}\r\n")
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

  defp validate_id(_cache_pid, @default_id, _prev_id) do
    {:error, @is_default_error}
  end

  defp validate_id(cache_pid, current_id, prev_id) do
    if String.ends_with?(current_id, "*") do
      handle_auto_computed_id(cache_pid, current_id, prev_id)
    else
      id_higher_than_prev(current_id, prev_id)
    end
  end

  defp id_higher_than_prev(full_current_id, prev_full_id) do
    {current_time_part, current_sequence_part} = convert_to_id(full_current_id)
    {prev_time_part, prev_sequence_part} = convert_to_id(prev_full_id)

    cond do
      current_time_part > prev_time_part ->
        {:ok, full_current_id}

      current_time_part == prev_time_part and current_sequence_part > prev_sequence_part ->
        {:ok, full_current_id}

      true ->
        {:error, @error}
    end
  end

  defp handle_auto_computed_id(cache_pid, id, prev_id) do
    {current_time_part, "*"} = convert_to_id(id)
    {_prev_time_part, prev_sequence_part} = convert_to_id(prev_id)

    str_current_time_part = Integer.to_string(current_time_part)

    if RedisCache.key_in_cache?(cache_pid, str_current_time_part) do
      {:ok, str_current_time_part <> "-#{Integer.to_string(prev_sequence_part + 1)}"}
    else
      if current_time_part == 0 do
        {:ok, str_current_time_part <> "-1"}
      else
        {:ok, str_current_time_part <> "-0"}
      end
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
end
