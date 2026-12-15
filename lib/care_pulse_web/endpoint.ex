defmodule CarePulseWeb.Endpoint do
  @moduledoc """
  Phoenix endpoint: HTTP (JSON API + GraphQL) and the websocket used by
  Absinthe GraphQL subscriptions.
  """

  use Phoenix.Endpoint, otp_app: :care_pulse
  use Absinthe.Phoenix.Endpoint

  socket "/socket", CarePulseWeb.UserSocket,
    websocket: true,
    longpoll: false

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Logger

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.Head

  plug CarePulseWeb.Router
end
