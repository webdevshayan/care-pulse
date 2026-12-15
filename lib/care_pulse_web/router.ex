defmodule CarePulseWeb.Router do
  @moduledoc """
  API router. GraphQL lives at POST /api/graphql (Absinthe), GraphiQL is
  exposed at /api/graphiql in development only, and /healthz backs the
  k8s probes.
  """

  use Phoenix.Router

  import Plug.Conn
  import Phoenix.Controller
  import CORSPlug, only: [cors_plug: 0]

  pipeline :api do
    plug :cors_plug
    plug :accepts, ["json"]
    plug CarePulseWeb.Plugs.Auth
  end

  scope "/api" do
    pipe_through :api

    forward "/graphql", Absinthe.Plug,
      schema: CarePulseWeb.Schema,
      json_codec: Jason

    if Application.compile_env(:care_pulse, :dev_routes, false) do
      forward "/graphiql", Absinthe.Plug.GraphiQL,
        schema: CarePulseWeb.Schema,
        interface: :simple
    end
  end

  get "/healthz", CarePulseWeb.HealthController, :show

  match :*, "/*_path", CarePulseWeb.FallbackController, :not_found
end
