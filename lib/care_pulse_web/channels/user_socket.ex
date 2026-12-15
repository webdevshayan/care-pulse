defmodule CarePulseWeb.UserSocket do
  @moduledoc """
  Phoenix socket that carries Absinthe GraphQL subscriptions. Client joins
  with an optional auth token (`{"token": "<jwt>"}` on the socket connect
  params), then drives subscriptions over the standard Absinthe Phoenix
  protocol (`absinthe` control documents).
  """

  use Phoenix.Socket
  use Absinthe.Phoenix.Socket, schema: CarePulseWeb.Schema

  def id(_socket), do: nil
end
