defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id(stream) do
    IO.inspect(stream, label: "TEST2")
  end
end
