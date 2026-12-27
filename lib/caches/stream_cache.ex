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
          Enum.max_by(stream, fn {id, _entry} -> id end)
      end

    {:reply, most_recent, state}
  end

  @impl true
  def handle_call({:add, key_value_pair}, _from, state) do
    [{key, value}] = Map.to_list(key_value_pair)

    new_state =
      case Map.get(state, key) do
        nil ->
          id = value |> Stream.get_stream_id() |> Stream.convert_id_to_number()
          Map.put(state, key, %{id => value})

        stream ->
          id = value |> Stream.get_stream_id() |> Stream.convert_id_to_number()
          Map.put(state, key, Map.put(stream, id, value))
      end

    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:get_in_range, key, start, stop}, _from, state) do
    entries_in_range =
      case Map.get(state, key) do
        nil ->
          []

        stream ->
          get_range(stream, start, stop)
      end

    {:reply, entries_in_range, state}
  end

  @impl true
  def handle_call({:get_by_id_and_stream, key, id}, _from, state) do
    IO.inspect(state)

    entry =
      case Map.get(state, key) do
        nil ->
          nil

        stream ->
          get_in_stream(stream, id)
      end

    {:reply, entry, state}
  end

  @doc """
  public API
  """

  def get_between_range(pid, key, start, stop) do
    case GenServer.call(pid, {:get_in_range, key, start, stop}) do
      [] -> :not_in
      entries -> entries
    end
  end

  def set(pid, key_value_pair) do
    GenServer.call(pid, {:add, key_value_pair})
  end

  def get_most_recent(pid, key) do
    case GenServer.call(pid, {:get_most_recent, key}) do
      nil -> :empty
      value -> value
    end
  end

  def get_in_stream(pid, key, id) do
    case GenServer.call(pid, {:get_by_id_and_stream, key, id}) do
      nil -> :not_found
      entry -> entry
    end
  end

  defp get_range(stream, start, stop) do
    start = Stream.range_start(start)
    stop = Stream.range_stop(stop)

    stream
    |> Enum.filter(fn {id, _entry} -> id >= start and id <= stop end)
    |> Enum.sort_by(fn {id, _entry} -> id end)
    |> Enum.map(fn {_id, entry} -> entry end)
  end

  defp get_in_stream(stream, id) do
    IO.inspect(stream)
    id = Stream.parse_bound(id, :infinity)

    stream
    |> Enum.filter(fn {current_id, _entry} -> current_id >= id end)
    |> Enum.sort_by(fn {current_id, _entry} -> current_id end)
    |> Enum.map(fn {_id, entry} -> entry end)
  end
end
