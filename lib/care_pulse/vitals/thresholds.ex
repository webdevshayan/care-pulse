defmodule CarePulse.Vitals.Thresholds do
  @moduledoc """
  Backwards-compatible alias for `CarePulse.Vitals.Rules` (the pure threshold
  engine referenced across the dashboard and load-test docs).
  """

  defdelegate evaluate(vitals), to: CarePulse.Vitals.Rules
end
