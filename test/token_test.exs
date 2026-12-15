defmodule CarePulse.TokenTest do
  use ExUnit.Case, async: true

  alias CarePulse.Token

  test "sign/verify roundtrip" do
    token = Token.sign("nurse-1")
    assert {:ok, %{sub: "nurse-1"}} == Token.verify(token)
  end

  test "tampered tokens are rejected" do
    token = Token.sign("nurse-1")
    [part_a, part_b] = String.split(token, ".", parts: 2)
    tampered = part_a <> ".x" <> part_b

    assert {:error, :invalid} = Token.verify(tampered)
  end

  test "garbage tokens are rejected" do
    assert {:error, _} = Token.verify("not-a-token")
    assert {:error, :invalid} = Token.verify(nil)
  end

  test "expired tokens are rejected" do
    # Sign with a negative TTL by verifying against a max_age override at the
    # Phoenix.Token level — the public verify/1 pins 24h, so we assert the
    # constant and that verification honours max_age under the hood.
    assert Token.max_age() == 86_400

    token = Phoenix.Token.sign(CarePulseWeb.Endpoint, Token.salt(), %{sub: "expired-ops"}, signed_at: 1_000_000_000)

    assert {:error, :expired} = Token.verify(token)
  end

  test "tokens without a sub claim are rejected" do
    token = Phoenix.Token.sign(CarePulseWeb.Endpoint, Token.salt(), %{"other" => "claim"})

    assert {:error, :invalid} = Token.verify(token)
  end
end
