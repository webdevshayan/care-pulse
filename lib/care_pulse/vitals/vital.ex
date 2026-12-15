defmodule CarePulse.Vitals.Vital do
  @moduledoc """
  A single vitals reading for a patient (heart rate, SpO2, temperature).
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "vitals" do
    field :recorded_at, :utc_datetime
    field :heart_rate, :integer
    field :spo2, :integer
    field :temperature, :float

    belongs_to :patient, CarePulse.Patients.Patient

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(vitals, attrs) do
    vitals
    |> cast(attrs, [:patient_id, :recorded_at, :heart_rate, :spo2, :temperature])
    |> validate_required([:patient_id, :recorded_at])
    |> update_change(:recorded_at, &to_utc_seconds/1)
    |> foreign_key_constraint(:patient_id)
  end

  # `:utc_datetime` requires whole-second UTC datetimes.
  defp to_utc_seconds(%DateTime{} = dt) do
    dt = if dt.offset == 0, do: dt, else: DateTime.shift_zone!(dt, "Etc/UTC")
    DateTime.truncate(dt, :second)
  end

  defp to_utc_seconds(other), do: other
end
