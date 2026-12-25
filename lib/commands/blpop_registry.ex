defmodule Commands.BLPopRegistry do
  @moduledoc """
  Tracks which processes are waiting for BLPOP on which keys.
  Stores a queue per key so the longest-waiting client is served first.
  """

  use Agent

  def start_link(_opts \\ []) do
    Agent.start_link(fn -> %{} end, name: __MODULE__)
  end

  @doc "Register a waiting BLPOP client. Returns :ok."
  def register(key, client_socket, pid) do
    Agent.update(__MODULE__, fn state ->
      queue = Map.get(state, key, :queue.new())
      Map.put(state, key, :queue.in({client_socket, pid}, queue))
    end)
  end

  @doc """
  Pairs the oldest waiter for a key with an element from `pop_fun`, in one step.
  `pop_fun` returns `[element]` or `nil`; on `nil` the waiter stays registered.
  """
  def claim(key, pop_fun) do
    Agent.get_and_update(__MODULE__, fn state ->
      with {:ok, queue} <- Map.fetch(state, key),
           {{:value, waiter}, rest} <- :queue.out(queue),
           [element] <- pop_fun.() do
        {{:ok, waiter, element}, put_queue(state, key, rest)}
      else
        _ -> {:empty, state}
      end
    end)
  end

  @doc "Remove a waiter. Returns :not_found if it was already claimed."
  def unregister(key, pid) do
    Agent.get_and_update(__MODULE__, fn state ->
      queue = Map.get(state, key, :queue.new())
      rest = :queue.filter(fn {_socket, waiter_pid} -> waiter_pid != pid end, queue)

      if :queue.len(rest) == :queue.len(queue),
        do: {:not_found, state},
        else: {:ok, put_queue(state, key, rest)}
    end)
  end

  defp put_queue(state, key, queue) do
    if :queue.is_empty(queue), do: Map.delete(state, key), else: Map.put(state, key, queue)
  end
end
