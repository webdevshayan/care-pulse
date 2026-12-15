# The memory queue/storage adapters back the report pipeline in tests; the
# application supervision tree skips them (reports_enabled: false), so the
# test harness starts them once here (idempotent).
{:ok, _} = CarePulse.Reports.Queue.Memory.start_link()
{:ok, _} = CarePulse.Reports.Storage.Memory.start_link()

ExUnit.start(exclude: [:skip])
Ecto.Adapters.SQL.Sandbox.mode(CarePulse.Repo, :manual)
