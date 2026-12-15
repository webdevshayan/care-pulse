defmodule CarePulseWeb.Schema.QueryTest do
  use CarePulse.DataCase, async: true

  alias CarePulse.Alerts

  def run(document, variables \\ %{}) do
    Absinthe.run(document, CarePulseWeb.Schema, variables: variables)
  end

  describe "patients query" do
    test "returns inserted patients with their fields", %{test: test} do
      _a = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-Q1"})

      doc = """
      query PatientsQuery($limit: Int) {
        patients(limit: $limit) { id name mrn }
      }
      """

      assert {:ok, %{data: data}} = run(doc, %{"limit" => 10})
      assert [%{"name" => name, "mrn" => "MRN-Q1"}] = data["patients"]
      assert name == Atom.to_string(test)
    end

    test "patient lookup by id resolves associated alerts", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-Q2"})
      assert {:ok, _vitals, alert} = ingest_fixture(patient, desaturated_metrics())

      doc = """
      query PatientQuery($id: ID!) {
        patient(id: $id) { id name alerts { id severity message acknowledgedAt } }
      }
      """

      assert {:ok, %{data: data}} = run(doc, %{"id" => patient.id})
      assert data["patient"]["id"] == to_string(patient.id)
      assert [%{"id" => alert_id, "severity" => "critical"}] = data["patient"]["alerts"]
      assert alert_id == to_string(alert.id)
    end

    test "missing patient yields a structured error" do
      doc = "query { patient(id: \"999999999\") { id } }"

      assert {:ok, %{errors: errors}} = run(doc)
      assert [%{message: message}] = errors
      assert message =~ "not found"
    end
  end

  describe "appointmentsByDay query" do
    test "returns the appointments scheduled on the given day", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-Q3"})

      assert {:ok, appointment} =
               CarePulse.Appointments.schedule(
                 %{"scheduled_at" => ~U[2026-03-02T10:00:00Z], "reason" => "Check-in"},
                 patient.id
               )

      doc = """
      query DayQuery($date: Date!) {
        appointmentsByDay(date: $date) { id status reason patient { id } }
      }
      """

      assert {:ok, %{data: data}} = run(doc, %{"date" => "2026-03-02"})
      ids = Enum.map(data["appointmentsByDay"], & &1["id"])
      assert to_string(appointment.id) in ids
    end
  end

  describe "alerts query" do
    test "activeOnly filters acknowledged alerts", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-Q4"})
      {:ok, _v, a1} = ingest_fixture(patient, desaturated_metrics())
      {:ok, _v, a2} = ingest_fixture(patient, tachycardic_metrics())
      {:ok, _} = Alerts.acknowledge(a2.id)

      doc = """
      query AlertsQuery($activeOnly: Boolean) {
        alerts(activeOnly: $activeOnly) { id severity acknowledgedAt }
      }
      """

      assert {:ok, %{data: data}} = run(doc, %{"activeOnly" => true})
      ids = Enum.map(data["alerts"], & &1["id"])
      assert to_string(a1.id) in ids
      refute to_string(a2.id) in ids
    end
  end

  describe "dashboardStats query" do
    test "aggregates counts", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-Q5"})
      ingest_fixture(patient, desaturated_metrics())

      doc = "query { dashboardStats { patientsCount appointmentsToday activeAlerts reportsReady } }"

      assert {:ok, %{data: %{"dashboardStats" => stats}}} = run(doc)
      assert stats["patientsCount"] >= 1
      assert stats["activeAlerts"] >= 1
      assert is_integer(stats["appointmentsToday"])
      assert is_integer(stats["reportsReady"])
    end
  end

  describe "health query" do
    test "returns ok" do
      assert {:ok, %{data: %{"health" => %{"status" => "ok"}}}} = run("query { health { status } }")
    end
  end
end
