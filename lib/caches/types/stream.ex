defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id(stream) do
    IO.inspect(stream)
  end
end
