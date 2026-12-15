defmodule CarePulse.Support.Factory do
  @moduledoc """
  Deterministic fixture builders. Helpers keep tests readable without a
  heavyweight fixture library.
  """

  alias CarePulse.{Patients, Vitals}

  @doc "Inserts a patient with a unique MRN derived from the test name."
  def patient_fixture(attrs \\ %{}) do
    name = Map.get(attrs, "name", "Test Patient")

    {:ok, patient} =
      Patients.create_patient(
        %{
          "name" => name,
          "mrn" => Map.get(attrs, "mrn", "MRN-" <> Integer.to_string(abs(:erlang.phash2(name, 9_999_999)))),
          "date_of_birth" => Map.get(attrs, "date_of_birth", "1990-01-01"),
          "phone" => Map.get(attrs, "phone", "+1-202-555-0000"),
          "notes" => Map.get(attrs, "notes", "created by factory")
        }
        |> Map.merge(Map.drop(attrs, ["name", "mrn"]))
      )

    patient
  end

  @doc "Ingests a vitals event for a patient (runs the full pipeline)."
  def ingest_fixture(patient, metrics, opts \\ []) do
    recorded_at =
      Keyword.get(opts, :recorded_at) || DateTime.utc_now() |> DateTime.truncate(:second)

    Vitals.ingest_event(%{
      "patient_id" => patient.id,
      "recorded_at" => recorded_at,
      "metrics" => metrics
    })
  end

  def normal_metrics do
    %{"heart_rate" => 72, "spo2" => 98, "temperature" => 36.6}
  end

  def tachycardic_metrics do
    %{"heart_rate" => 143, "spo2" => 97}
  end

  def desaturated_metrics do
    %{"heart_rate" => 88, "spo2" => 84}
  end
end
