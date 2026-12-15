defmodule CarePulse.Repo do
  @moduledoc """
  Postgres repository for Care Pulse.
  """

  use Ecto.Repo,
    otp_app: :care_pulse,
    adapter: Ecto.Adapters.Postgres
end
