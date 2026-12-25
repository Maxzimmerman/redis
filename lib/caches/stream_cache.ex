defmodule StreamCache do
  use GenServer

  alias Caches.Types.Stream

  def start_link() do
    GenServer.start_link(__MODULE__, name: __MODULE__)
  end

  @impl true
  def init(_args) do
    data = %{}

    {:ok, data}
  end

  @impl true
  def handle_call({:delete, key}, _from, state) do
    value = Map.get(state, key)
    new_state = Map.drop(state, [key])
    {:reply, value, new_state}
  end

  @impl true
  def handle_call({:get, key}, _from, state) do
    value = state[key]
    {:reply, value, state}
  end

  @impl true
  def handle_call({:get_most_recent, key}, _from, state) do
    most_recent =
      case Map.get(state, key) do
        nil ->
          nil

        stream ->
          stream
          |> Map.to_list()
          |> List.last()
      end

    IO.inspect(most_recent)

    {:reply, most_recent, state}
  end

  @impl true
  def handle_call({:in_cache, time_part_of_key}, _from, state) do
    if state == %{} do
      {:reply, false, state}
    else
      ids =
        Map.values(state)
        |> Enum.map(fn stream -> Stream.get_stream_id(stream) |> Stream.get_time_part_of_id() end)

      {:reply, time_part_of_key in ids, state}
    end
  end

  @impl true
  def handle_call({:add, key_value_pair}, _from, state) do
    [{key, value}] = Map.to_list(key_value_pair)

    IO.inspect(key)
    IO.inspect(Map.get(state, key))

    new_state =
      case Map.get(state, key) do
        nil ->
          IO.puts("new stream")
          id = Stream.get_stream_id(value)
          Map.put(state, key, %{id => value})

        stream ->
          IO.puts("not new stream")
          IO.inspect(value)
          id = Stream.get_stream_id(value)
          Map.put(state, key, Map.put(stream, id, value))
      end

    IO.inspect(new_state)

    {:reply, :ok, new_state}
  end

  @doc """
  list operations
  """

  @impl true
  def handle_call({:update, key_value_pair}, _from, state) do
    [{key, values}] = Map.to_list(key_value_pair)
    new_list = :queue.join(Map.get(state, key), :queue.from_list(values))
    new_state = Map.put(state, key, new_list)
    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:update_prepend, key_value_pair}, _from, state) do
    [{key, value}] = Map.to_list(key_value_pair)
    new_list = :queue.join(:queue.from_list(value), Map.get(state, key))
    new_state = Map.put(state, key, new_list)
    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:get_length, key}, _form, state) do
    case state[key] do
      nil -> {:reply, nil, state}
      list -> {:reply, :queue.len(list), state}
    end
  end

  @doc """
  public API
  """

  def get_between_range(pid, key, start, stop) do
    GenServer.call(pid, {:get_in_range, start, stop})
  end

  def key_in_cache?(pid, time_part_of_key) do
    GenServer.call(pid, {:in_cache, time_part_of_key})
  end

  def set(pid, key_value_pair) do
    GenServer.call(pid, {:add, key_value_pair})
  end

  def get_most_recent(pid, key) do
    IO.puts("j")

    case GenServer.call(pid, {:get_most_recent, key}) do
      nil -> :empty
      value -> value
    end
  end
end
