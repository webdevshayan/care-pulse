defmodule CarePulseWeb.Plugs.Auth do
  @moduledoc """
  Bearer-token authentication on the /api scope.

  Enforcement is controlled by the `auth_required` key of the `:care_pulse`
  application environment (AUTH_REQUIRED env var in production; off in
  dev/test by default so the dashboard and GraphiQL work out of the box).

  When enabled, requests must carry `Authorization: Bearer <token>` where the
  token is a `Phoenix.Token` issued by `CarePulse.Token` (see
  `CarePulse.Token.issue/1`). On success the decoded claims are assigned as
  `conn.assigns.current_user` and also made available to Absinthe through the
  context. On failure the request is halted with a 401 JSON body.
  """

  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    if Application.get_env(:care_pulse, :auth_required, false) do
      authenticate(conn)
    else
      assign(conn, :current_user, nil)
    end
  end

  defp authenticate(conn) do
    case bearer_token(conn) do
      nil ->
        unauthorized(conn, "Authentication required: missing bearer token.")

      token ->
        case CarePulse.Token.verify(token) do
          {:ok, claims} ->
            conn
            |> assign(:current_user, claims)

          {:error, _reason} ->
            unauthorized(conn, "Authentication required: invalid or expired token.")
        end
    end
  end

  defp bearer_token(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] -> token
      ["bearer " <> token] -> token
      _ -> nil
    end
  end

  defp unauthorized(conn, message) do
    conn
    |> put_status(:unauthorized)
    |> Phoenix.Controller.json(%{errors: %{detail: message}})
    |> halt()
  end
end
