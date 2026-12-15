defmodule CarePulseWeb.Schema.Resolvers.Dashboard do
  @moduledoc "Dashboard aggregate resolver."

  alias CarePulse.Alerts
  alias CarePulse.Appointments
  alias CarePulse.Patients
  alias CarePulse.Reports

  def stats(_parent, _args, _info) do
    today = Date.utc_today()

    {:ok,
     %{
       patients_count: Patients.count(),
       appointments_today: Appointments.count_for_day(today),
       active_alerts: Alerts.count_active(),
       reports_ready: Reports.count_ready()
     }}
  end
end
