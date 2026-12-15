defmodule CarePulseWeb.HealthController do
  @moduledoc "Liveness/readiness probe endpoint backing /healthz."

  use Phoenix.Controller, formats: [json: "JSON"]

  def show(conn, _params) do
    json(conn, %{status: "ok", service: "care_pulse", time: DateTime.utc_now() |> DateTime.to_iso8601()})
  end
end
