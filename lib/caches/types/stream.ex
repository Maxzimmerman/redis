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
    [first, second] = String.split(id, "-")
    {String.to_integer(first), String.to_integer(second)}
  end

  # XRANGE bounds may omit the sequence part, or be "-" / "+" for min / max.
  def range_start("-"), do: {0, 0}
  def range_start(id), do: parse_bound(id, 0)

  # Atoms sort after integers, so :infinity is above every real id part.
  def range_stop("+"), do: {:infinity, :infinity}
  def range_stop(id), do: parse_bound(id, :infinity)

  defp parse_bound(id, default_sequence) do
    case String.split(id, "-") do
      [time] -> {String.to_integer(time), default_sequence}
      [_time, _sequence] -> convert_id_to_number(id)
    end
  end
end
