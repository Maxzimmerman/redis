defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id({_, %__MODULE__{id: id}}) do
    IO.inspect(id, label: "HEREJk:")
    id
  end

  def get_stream_id(%__MODULE__{id: id}) do
    IO.inspect(id, label: "HEREJk:")
    id
  end

  def get_stream_id(_), do: nil
end
