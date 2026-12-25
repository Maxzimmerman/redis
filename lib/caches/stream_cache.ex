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

  @impl true
  def handle_call({:get_in_range, key, start, stop}, _from, state) do
    IO.inspect(state)

    entries_in_range =
      case Map.get(state, key) do
        nil ->
          IO.puts("not in cache")
          []

        stream ->
          IO.inspect(stream)
          get_range(stream, start, stop)
      end

    {:reply, entries_in_range, state}
  end

  defp get_range(stream, start, stop) do
    ids_in_range =
      Map.keys(stream)
      |> Enum.filter(fn id -> id >= start and id <= stop end)

    entries_in_range =
      for id <- ids_in_range do
        Map.get(stream, id)
      end

    entries_in_range
  end

  @doc """
  public API
  """

  def get_between_range(pid, key, start, stop) do
    GenServer.call(pid, {:get_in_range, key, start, stop})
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
