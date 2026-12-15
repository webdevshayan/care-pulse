defmodule CarePulseWeb.FallbackController do
  @moduledoc "Catch-all 404 renderer for unmatched API paths."

  use Phoenix.Controller, formats: [json: "JSON"]

  def not_found(conn, _params) do
    conn
    |> put_status(:not_found)
    |> json(%{errors: %{detail: "Not found"}})
  end
end
