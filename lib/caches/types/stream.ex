defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id({_, %__MODULE__{id: id}}), do: id

  def get_stream_id(%__MODULE__{id: id}), do: id

  def get_stream_id(_), do: nil

  def get_time_part_of_id(id) when is_binary(id) do
    [first | _] = String.split(id, "-")
    first
  end
end
