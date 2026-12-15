defmodule CarePulse.Token do
  @moduledoc """
  Bearer-token authentication for the Care Pulse API.

  Tokens are signed with `Phoenix.Token` using the endpoint's
  `secret_key_base` and are valid for 24 hours. They carry the `sub` claim
  identifying the operator (dashboard user) they were issued for.

  ## Issuing tokens

  Tokens are minted outside the application (the dashboard backend or an
  operator script) with `Phoenix.Token.sign/4` using the same
  `secret_key_base`/salt pair, e.g.:

      Phoenix.Token.sign(CarePulseWeb.Endpoint, "care_pulse_api", %{sub: "nurse-1"})

  and are then sent as `Authorization: Bearer <token>`.
  """

  @salt "care_pulse_api"
  @max_age 86_400

  @doc "Salt used when signing and verifying tokens."
  def salt, do: @salt

  @doc "Maximum token age in seconds (24 hours)."
  def max_age, do: @max_age

  @doc """
  Signs a token for the given subject (e.g. an operator id or login name).
  """
  @spec sign(term()) :: String.t()
  def sign(subject) do
    Phoenix.Token.sign(endpoint(), @salt, %{sub: subject})
  end

  @doc """
  Verifies a token and returns its claims (`%{sub: subject}`) or an error
  tuple: `{:error, :invalid}` | `{:error, :expired}` | `{:error, :missing}`.
  """
  @spec verify(String.t()) :: {:ok, %{sub: term()}} | {:error, atom()}
  def verify(token) when is_binary(token) do
    case Phoenix.Token.verify(endpoint(), @salt, token, max_age: @max_age) do
      {:ok, claims} when is_map(claims) ->
        subject = Map.get(claims, :sub) || Map.get(claims, "sub")

        case subject do
          nil -> {:error, :invalid}
          subject -> {:ok, %{sub: subject}}
        end

      {:ok, _claims} ->
        {:error, :invalid}

      {:error, reason} ->
        {:error, reason}
    end
  end

  def verify(_token), do: {:error, :invalid}

  defp endpoint, do: CarePulseWeb.Endpoint
end
