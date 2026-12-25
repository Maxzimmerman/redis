defmodule Commands.BLPop do
  @moduledoc """
  Exactly right. One small correction — the RPUSH doesn't send the event "to the blocked process." The event handler runs in the RPUSH process, and it:

  1. Asks the Agent: "who's been waiting longest for this key?"
  2. Agent returns {socket, pid}
  3. RPUSH process uses socket to send the TCP response to the right client
  4. RPUSH process uses pid to send(pid, {:blpop_result, ...}) — this is what wakes up the blocked process

  Two separate things: the socket is for talking to the client over TCP, the pid is for unblocking the frozen process so it can loop back to handle_client_async and read the next command.
  """
  @behaviour Commands.Behaviour
  @behaviour Events.Handler
  require Logger

  alias Events.Event
  alias Commands.BLPopRegistry

  @impl true
  def execute(client, [key, timeout], cache_pid) do
    # Register before checking the list, so a push in between is not missed
    BLPopRegistry.register(key, client, self())
    serve_waiters(key, cache_pid)

    receive do
      {:blpop_result, _key, _element} -> :ok
    after
      parse_timeout(timeout) -> handle_timeout(client, key)
    end
  end

  # Called by EventDispatcher when an element is pushed to a list
  @impl true
  def handle_event(%Event{type: "element_added"} = event) do
    serve_waiters(event.payload.list_key, event.payload.cache_pid)
  end

  # Hands out elements, longest-waiting client first, until either runs out
  defp serve_waiters(key, cache_pid) do
    case BLPopRegistry.claim(key, fn -> RedisCache.pop_left(key, "1", cache_pid) end) do
      {:ok, {client_socket, pid}, element} ->
        resp = "*2\r\n$#{byte_size(key)}\r\n#{key}\r\n$#{byte_size(element)}\r\n#{element}\r\n"

        :gen_tcp.send(client_socket, resp)
        send(pid, {:blpop_result, key, element})
        serve_waiters(key, cache_pid)

      :empty ->
        :ok
    end
  end

  defp handle_timeout(client, key) do
    case BLPopRegistry.unregister(key, self()) do
      :ok ->
        :gen_tcp.send(client, "*-1\r\n")

      :not_found ->
        # Already claimed by a push, which is sending the reply
        receive do
          {:blpop_result, _key, _element} -> :ok
        end
    end
  end

  # Timeout 0 = block indefinitely
  defp parse_timeout(timeout) do
    {seconds, _} = Float.parse(timeout)
    if seconds == 0, do: :infinity, else: ceil(seconds * 1000)
  end
end
