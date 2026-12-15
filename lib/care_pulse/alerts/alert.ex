defmodule CarePulse.Alerts.Alert do
  @moduledoc """
  A clinical alert raised when a vitals reading breached the thresholds in
  `CarePulse.Vitals.Rules`. Severity is `"high"` or `"critical"`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @severities ~w(high critical)

  schema "alerts" do
    field :severity, :string
    field :message, :string
    field :acknowledged_at, :utc_datetime

    belongs_to :patient, CarePulse.Patients.Patient

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(alert, attrs) do
    alert
    |> cast(attrs, [:patient_id, :severity, :message, :acknowledged_at])
    |> validate_required([:patient_id, :severity, :message])
    |> validate_inclusion(:severity, @severities)
    |> foreign_key_constraint(:patient_id)
  end
end
