defmodule CarePulseWeb.Plugs.AuthTest do
  use ExUnit.Case, async: false
  import Plug.Conn
  import Phoenix.ConnTest

  @endpoint CarePulseWeb.Endpoint

  alias CarePulse.Token
  alias CarePulseWeb.Plugs.Auth

  defp call_with(headers, opts \\ []) do
    build_conn()
    |> Map.merge(%{req_headers: headers})
    |> Auth.call(Auth.init(opts))
  end

  test "passes through when auth is not required (dev/test default)" do
    Application.put_env(:care_pulse, :auth_required, false)

    conn = call_with([])
    refute conn.halted
    assert conn.assigns.current_user == nil
  end

  test "assigns current_user for a valid bearer token when auth is on" do
    Application.put_env(:care_pulse, :auth_required, true)
    token = Token.sign("nurse-1")

    conn = call_with([{"authorization", "Bearer " <> token}])

    refute conn.halted
    assert conn.assigns.current_user == %{sub: "nurse-1"}
  end

  test "halts with 401 for a missing token when auth is on" do
    Application.put_env(:care_pulse, :auth_required, true)

    conn = call_with([])

    assert conn.halted
    assert conn.status == 401
  end

  test "halts with 401 for an invalid token when auth is on" do
    Application.put_env(:care_pulse, :auth_required, true)

    conn = call_with([{"authorization", "Bearer garbage.token.here"}])

    assert conn.halted
    assert conn.status == 401
  end

  test "accepts case-insensitive bearer scheme" do
    Application.put_env(:care_pulse, :auth_required, true)
    token = Token.sign("ops-2")

    conn = call_with([{"authorization", "bearer " <> token}])

    refute conn.halted
    assert conn.assigns.current_user == %{sub: "ops-2"}
  after
    Application.put_env(:care_pulse, :auth_required, false)
  end
end
