defmodule CarePulse.Vitals.IngestTest do
  use CarePulse.DataCase, async: true

  alias CarePulse.{Alerts, Vitals}

  describe "ingest_event/1" do
    test "stores a normal reading without raising an alert", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test)})

      subscribe("vitals:lobby")

      assert {:ok, vitals, nil} =
               ingest_fixture(patient, normal_metrics(),
                 recorded_at: ~U[2026-03-01T09:00:00Z]
               )

      assert vitals.patient_id == patient.id
      assert vitals.heart_rate == 72
      assert vitals.spo2 == 98
      assert_receive {:vitals_recorded, event}
      assert event.patient_id == patient.id
      refute_receive {:alert_created, _}
      assert Vitals.count_for_patient(patient.id) == 1
    end

    test "persisting a breach creates an alert and fans out both events", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test)})

      subscribe("alerts:lobby")

      assert {:ok, vitals, alert} =
               ingest_fixture(patient, tachycardic_metrics(),
                 recorded_at: ~U[2026-03-01T09:05:00Z]
               )

      assert alert.patient_id == patient.id
      assert alert.severity == "high"
      assert alert.message =~ "143"
      assert vitals.heart_rate == 143

      assert_receive {:alert_created, event}
      assert event.id == alert.id

      assert Alerts.count_active() >= 1
    end

    test "critical desaturation reaches the alerts table", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test)})
      assert {:ok, _vitals, alert} = ingest_fixture(patient, desaturated_metrics())
      assert alert.severity == "critical"
    end

    test "rejects an unknown patient", %{test: test} do
      assert {:error, changeset} =
               ingest_event_for_missing_patient()

      assert errors_on(changeset) |> Map.has_key?(:patient_id)
    end

    test "rejects a malformed recorded_at", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test)})

      assert {:error, changeset} =
               Vitals.ingest_event(%{
                 "patient_id" => patient.id,
                 "recorded_at" => "not-a-date",
                 "metrics" => %{"heart_rate" => 70}
               })

      assert errors_on(changeset) |> Map.has_key?(:recorded_at)
    end

    test "rejects events without required fields" do
      assert {:error, changeset} = Vitals.ingest_event(%{"metrics" => %{}})
      errors = errors_on(changeset)
      assert Map.has_key?(errors, :patient_id)
      assert Map.has_key?(errors, :recorded_at)
    end

    test "lists readings newest first", %{test: test} do
      patient = patient_fixture(%{"name" => Atom.to_string(test)})

      {:ok, first, _} = ingest_fixture(patient, normal_metrics(), recorded_at: ~U[2026-03-01T08:00:00Z])
      {:ok, second, _} = ingest_fixture(patient, normal_metrics(), recorded_at: ~U[2026-03-01T09:00:00Z])

      [latest, previous | _] = Vitals.recent_for_patient(patient.id)
      assert latest.id == second.id
      assert previous.id == first.id
    end
  end

  defp ingest_event_for_missing_patient do
    Vitals.ingest_event(%{
      "patient_id" => 999_999_999,
      "recorded_at" => "2026-03-01T09:00:00Z",
      "metrics" => %{"heart_rate" => 70}
    })
  end
end
