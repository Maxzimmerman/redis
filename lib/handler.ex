defmodule Commands.Handler do
  require Logger

  alias Commands.Ping
  alias Commands.Echo
  alias Commands.Set
  alias Commands.Get
  alias Commands.RPush
  alias Commands.LPush
  alias Commands.LRange
  alias Commands.LLen
  alias Commands.LPop
  alias Commands.BLPop
  alias Commands.Type
  alias Commands.XADD
  alias Commands.XRange
  alias Commands.XRead

  @commands %{
    "PING" => {Ping, :none},
    "ECHO" => {Echo, :none},
    "SET" => {Set, :list},
    "GET" => {Get, :list},
    "RPUSH" => {RPush, :list},
    "LPUSH" => {LPush, :list},
    "LRANGE" => {LRange, :list},
    "LLEN" => {LLen, :list},
    "LPOP" => {LPop, :list},
    "BLPOP" => {BLPop, :list},
    "TYPE" => {Type, :all},
    "XADD" => {XADD, :stream},
    "XRANGE" => {XRange, :stream},
    "XREAD" => {XRead, :stream}
  }

  def handle_connections_async(socket, {redis_cache_pid, stream_cache_pid}) do
    case :gen_tcp.accept(socket) do
      {:ok, client} ->
        {:ok, pid} =
          Task.start(fn -> handle_client_async(client, {redis_cache_pid, stream_cache_pid}) end)

        :gen_tcp.controlling_process(client, pid)

      {:error, reason} ->
        Logger.error("Error accepting connection: #{reason}")
    end

    handle_connections_async(socket, {redis_cache_pid, stream_cache_pid})
  end

  def handle_client_async(client, {redis_cache_pid, stream_cache_pid}) do
    case :gen_tcp.recv(client, 0) do
      {:ok, data} ->
        {command, message} = encode_data(data)

        maybe_execute_with_cache(client, command, message, {redis_cache_pid, stream_cache_pid})

        handle_client_async(client, {redis_cache_pid, stream_cache_pid})

      {:error, :closed} ->
        :gen_tcp.close(client)
    end
  end

  defp maybe_execute_with_cache(client, command, message, {redis_cache_pid, stream_cache_pid}) do
    {module, cache_type} = find_command(command)

    case cache_type do
      :none -> module.execute(client, message, nil)
      :list -> module.execute(client, message, redis_cache_pid)
      :stream -> module.execute(client, message, stream_cache_pid)
      :all -> module.execute(client, message, {redis_cache_pid, stream_cache_pid})
    end
  end

  defp find_command(command) do
    Map.fetch!(@commands, command)
  end

  defp encode_data(data) do
    parts = String.split(data, "\r\n", trim: true)

    args =
      Enum.reject(parts, fn s ->
        (String.starts_with?(s, "*") and s != "*") or String.starts_with?(s, "$")
      end)

    command = List.first(args) |> String.upcase()
    {command, Enum.drop(args, 1)}
  end
end
