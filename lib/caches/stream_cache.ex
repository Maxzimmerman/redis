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
  def handle_call(:get_most_recent, _from, state) do
    most_recent =
      state
      |> Map.to_list()
      |> List.last()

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
    new_state = Map.put(state, key, value)

    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:get_in_range, start, stop}, _from, state) do
    IO.inspect(state)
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
  def handle_call({:pop_right, key, number_to_remove}, _from, state) do
    number_to_remove = String.to_integer(number_to_remove)
    items_removed = Enum.slice(:queue.to_list(state[key]), 0, number_to_remove)

    updated_queue = pop_right(number_to_remove, state[key])
    updated_state = Map.put(state, key, updated_queue)

    {:reply, items_removed, updated_state}
  end

  @impl true
  def handle_call({:pop_left, key, number_to_remove}, _from, state) do
    number_to_remove = String.to_integer(number_to_remove)
    items_removed = Enum.slice(:queue.to_list(state[key]), 0, number_to_remove)

    updated_queue = pop_left_queue(number_to_remove, state[key])
    new_state = Map.put(state, key, updated_queue)

    {:reply, items_removed, new_state}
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

  def get_between_range(pid, start, stop) do
    GenServer.call(pid, {:get_in_range, start, stop})
  end

  def key_in_cache?(pid, time_part_of_key) do
    GenServer.call(pid, {:in_cache, time_part_of_key})
  end

  def set(pid, key_value_pair) do
    GenServer.call(pid, {:add, key_value_pair})
  end

  def get_most_recent(pid) do
    case GenServer.call(pid, :get_most_recent) do
      nil -> :empty
      value -> value
    end
  end
end
