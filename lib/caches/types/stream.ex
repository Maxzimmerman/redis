defmodule Caches.Types.Stream do
  defstruct id: nil, fields: %{}

  def get_stream_id({_, %__MODULE__{id: id}}), do: id

  def get_stream_id(%__MODULE__{id: id}), do: id

  def get_stream_id(_), do: nil
end
