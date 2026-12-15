# Seeds a realistic demo clinic: 6 patients, appointments spread across
# today, vitals over the last 6 hours (a few deliberate threshold breaches),
# the resulting alerts, and a couple of care reports.
#
# Run with: mix run priv/repo/seeds.exs
# Idempotent: clears the tables first.

import Ecto.Query

alias CarePulse.Repo
alias CarePulse.Reports
alias CarePulse.Reports.CareReport
alias CarePulse.Alerts
alias CarePulse.Alerts.Alert
alias CarePulse.Vitals
alias CarePulse.Vitals.Vital
alias CarePulse.Appointments
alias CarePulse.Appointments.Appointment
alias CarePulse.Patients
alias CarePulse.Patients.Patient

Repo.delete_all(CareReport)
Repo.delete_all(Alert)
Repo.delete_all(Vital)
Repo.delete_all(Appointment)
Repo.delete_all(Patient)

defmodule Seeds.Helpers do
  def utc(datetime), do: DateTime.truncate(datetime, :second)

  def days_ago(days, hour \\ 9, minute \\ 0) do
    DateTime.utc_now()
    |> DateTime.add(-days * 86_400, :second)
    |> then(fn dt ->
      DateTime.new!(DateTime.to_date(dt), Time.new!(hour, minute, 0), "Etc/UTC")
    end)
    |> utc()
  end

  def today_at(hour, minute \\ 0) do
    DateTime.utc_now()
    |> then(fn dt -> DateTime.new!(DateTime.to_date(dt), Time.new!(hour, minute, 0), "Etc/UTC") end)
    |> utc()
  end

  def minutes_ago(minutes) do
    DateTime.utc_now()
    |> DateTime.add(-minutes * 60, :second)
    |> utc()
  end
end

alias Seeds.Helpers

patient_rows = [
  {"Amara Okafor", "MRN-10241", 1978, "epilepsy, on levetiracetam"},
  {"Daniel Reyes", "MRN-10242", 1965, "post-cardiac surgery follow-up"},
  {"Fatima Zahra", "MRN-10243", 1992, "pregnancy, 32 weeks"},
  {"George Whitfield", "MRN-10244", 1954, "COPD, on home oxygen"},
  {"Priya Nair", "MRN-10245", 1988, "type 1 diabetes"},
  {"Tomasz Nowak", "MRN-10246", 1973, "hypertension"}
]

patient_records =
  Enum.map(patient_rows, fn {name, mrn, birth_year, notes} ->
    {:ok, patient} =
      Patients.create_patient(%{
        "name" => name,
        "mrn" => mrn,
        "date_of_birth" => "#{birth_year}-05-14",
        "phone" => "+1-202-555-01" <> String.slice(mrn, -2, 2),
        "notes" => notes
      })

    patient
  end)

[amara, daniel, fatima, george, priya, tomasz] = patient_records

appointments = [
  {amara, Helpers.today_at(8, 30), "scheduled", "Neurology check-in"},
  {daniel, Helpers.today_at(9, 0), "scheduled", "Cardiology follow-up"},
  {george, Helpers.today_at(10, 15), "scheduled", "Pulmonary function test"},
  {fatima, Helpers.today_at(11, 0), "scheduled", "Prenatal ultrasound"},
  {priya, Helpers.today_at(13, 30), "scheduled", "Endocrinology review"},
  {tomasz, Helpers.today_at(15, 0), "completed", "BP medication review"},
  {daniel, Helpers.days_ago(7, 9), "completed", "Surgical wound check"},
  {george, Helpers.days_ago(3, 11), "cancelled", "Respiratory consult"}
]

Enum.each(appointments, fn {patient, scheduled_at, status, reason} ->
  Appointments.schedule(
    %{"scheduled_at" => scheduled_at, "status" => status, "reason" => reason},
    patient.id
  )
end)

# Vitals over the last hours. Normal readings for most patients; two
# deliberate breaches (tachycardia for Daniel, desaturation for George) that
# exercise the alert pipeline end to end.
normal_reading = fn patient, minutes ->
  Vitals.ingest_event(%{
    "patient_id" => patient.id,
    "recorded_at" => Helpers.minutes_ago(minutes),
    "metrics" => %{
      "heart_rate" => 62 + rem(minutes, 22),
      "spo2" => 96 + rem(minutes, 4),
      "temperature" => 36.4 + rem(minutes, 3) * 0.1
    }
  })
end

patient_records
|> Enum.zip(Stream.cycle([12, 24]))
|> Enum.each(fn {patient, minutes} -> normal_reading.(patient, minutes) end)

Vitals.ingest_event(%{
  "patient_id" => daniel.id,
  "recorded_at" => Helpers.minutes_ago(30),
  "metrics" => %{"heart_rate" => 143, "spo2" => 96}
})

Vitals.ingest_event(%{
  "patient_id" => george.id,
  "recorded_at" => Helpers.minutes_ago(12),
  "metrics" => %{"heart_rate" => 92, "spo2" => 84}
})

# Keep the newest alert active for the dashboard; acknowledge the rest so
# both states are represented.
case Repo.all(from(a in Alert, where: is_nil(a.acknowledged_at), order_by: [desc: a.id])) do
  [latest | others] ->
    Enum.each(others, fn alert -> Alerts.acknowledge(alert.id) end)
    IO.puts("seeded #{length(others) + 1} alerts; keeping active: #{latest.message}")

  [] ->
    IO.puts("seeded 0 alerts")
end

{:ok, _} = Reports.request(daniel.id)
{:ok, _} = Reports.request(george.id)

IO.puts("Seeded #{length(patient_records)} patients with appointments, vitals, alerts and 2 care reports.")
