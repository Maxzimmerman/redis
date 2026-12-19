defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id({_, %__MODULE__{id: id}}), do: id

  def get_stream_id(%__MODULE__{id: id}), do: id

  def get_stream_id(_), do: nil

  def get_time_part_of_id(id) when is_binary(id) do
    [first | _] = String.split(id, "-")
    first
  end

  def convert_id_to_number(id) when is_binary(id) do
    [first | second] = String.split(id, "-")
    IO.puts(first)
    IO.puts(second)
    {first, second}
  end
end
