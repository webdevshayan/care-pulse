defmodule CarePulseWeb.Schema.MutationTest do
  use CarePulse.DataCase, async: true

  alias CarePulse.Reports

  def run(document, variables \\ %{}) do
    Absinthe.run(document, CarePulseWeb.Schema, variables: variables)
  end

  describe "createPatient" do
    test "creates and returns the patient" do
      doc = """
      mutation CreatePatient($name: String!, $mrn: String!) {
        createPatient(name: $name, mrn: $mrn) { id name mrn }
      }
      """

      assert {:ok, %{data: %{"createPatient" => patient}}} =
               run(doc, %{"name" => "Nadia Haddad", "mrn" => "MRN-M1"})

      assert patient["name"] == "Nadia Haddad"
      assert patient["mrn"] == "MRN-M1"
    end

    test "duplicate MRN produces a details-carrying error" do
      patient_fixture(%{"name" => "Existing", "mrn" => "MRN-M2"})

      doc = """
      mutation { createPatient(name: "Dup", mrn: "MRN-M2") { id } }
      """

      assert {:ok, %{errors: [error]}} = run(doc)
      assert error.message =~ "mrn"
      assert Enum.any?(error.details || [], &(&1.field == "mrn"))
    end
  end

  describe "scheduleAppointment / cancelAppointment / completeAppointment" do
    test "full scheduling lifecycle", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-M3"})

      doc = """
      mutation Schedule($patientId: ID!, $at: DateTime!) {
        scheduleAppointment(patientId: $patientId, scheduledAt: $at, reason: "Wound check") {
          id status reason scheduledAt patient { id }
        }
      }
      """

      assert {:ok, %{data: %{"scheduleAppointment" => appointment}}} =
               run(doc, %{"patientId" => patient.id, "at" => "2026-03-03T14:30:00Z"})

      assert appointment["status"] == "scheduled"
      assert appointment["patient"]["id"] == to_string(patient.id)

      cancel_doc = """
      mutation Cancel($id: ID!) { cancelAppointment(id: $id) { id status } }
      """

      assert {:ok, %{data: %{"cancelAppointment" => cancelled}}} =
               run(cancel_doc, %{"id" => appointment["id"]})

      assert cancelled["status"] == "cancelled"
    end

    test "unknown patient gives a not-found error" do
      doc = """
      mutation { scheduleAppointment(patientId: "999999999", scheduledAt: "2026-03-03T14:30:00Z") { id } }
      """

      assert {:ok, %{errors: [error]}} = run(doc)
      assert error.message =~ "not found"
    end
  end

  describe "recordVitals" do
    test "returns the raised alert when a threshold is breached", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-M4"})

      doc = """
      mutation RecordVitals($patientId: ID!, $at: DateTime!, $hr: Int, $o2: Int) {
        recordVitals(patientId: $patientId, recordedAt: $at, heartRate: $hr, spo2: $o2) {
          severity message patient { id }
        }
      }
      """

      assert {:ok, %{data: %{"recordVitals" => alert}}} =
               run(doc, %{"patientId" => patient.id, "at" => "2026-03-01T10:00:00Z", "hr" => 150, "o2" => 97})

      assert alert["severity"] == "high"
      assert alert["patient"]["id"] == to_string(patient.id)
    end

    test "returns null when the reading is within range", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-M5"})

      doc = """
      mutation { recordVitals(patientId: "#{patient.id}", recordedAt: "2026-03-01T10:00:00Z", heartRate: 72, spo2: 98) { id } }
      """

      assert {:ok, %{data: %{"recordVitals" => nil}}} = run(doc)
    end
  end

  describe "acknowledgeAlert" do
    test "stamps acknowledgedAt", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-M6"})
      {:ok, _v, alert} = ingest_fixture(patient, tachycardic_metrics())

      doc = """
      mutation Ack($id: ID!) { acknowledgeAlert(id: $id) { id acknowledgedAt severity } }
      """

      assert {:ok, %{data: %{"acknowledgeAlert" => acked}}} = run(doc, %{"id" => alert.id})
      assert acked["acknowledgedAt"] != nil
    end
  end

  describe "requestCareReport" do
    test "creates a report row (memory queue: status requested)", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test), "mrn" => "MRN-M7"})

      doc = """
      mutation Req($patientId: ID!) { requestCareReport(patientId: $patientId) { id status patient { id } } }
      """

      assert {:ok, %{data: %{"requestCareReport" => report}}} = run(doc, %{"patientId" => patient.id})
      assert report["status"] in ["requested", "queued"]
      assert report["patient"]["id"] == to_string(patient.id)
      assert Reports.get_care_report(report["id"])
    end
  end
end
