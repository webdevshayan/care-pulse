defmodule CarePulse.Reports.CareReport do
  @moduledoc """
  An async care summary report for a patient.

  Lifecycle: `"requested"` (enqueued for the worker), `"queued"` (created but
  the queue integration is disabled — local/demo mode), `"ready"` (summary
  built and uploaded to storage) or `"failed"`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @statuses ~w(requested queued ready failed)

  schema "care_reports" do
    field :status, :string, default: "requested"
    field :payload, :map

    belongs_to :patient, CarePulse.Patients.Patient

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(report, attrs) do
    report
    |> cast(attrs, [:patient_id, :status, :payload])
    |> validate_required([:patient_id])
    |> validate_inclusion(:status, @statuses)
    |> foreign_key_constraint(:patient_id)
  end
end
