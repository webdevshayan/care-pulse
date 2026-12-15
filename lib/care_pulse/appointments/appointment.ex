defmodule CarePulse.Appointments.Appointment do
  @moduledoc """
  A booked visit between a patient and the care team.

  `status` is one of `"scheduled"`, `"completed"` or `"cancelled"`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @statuses ~w(scheduled completed cancelled)

  schema "appointments" do
    field :scheduled_at, :utc_datetime
    field :status, :string, default: "scheduled"
    field :reason, :string

    belongs_to :patient, CarePulse.Patients.Patient

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(appointment, attrs) do
    appointment
    |> cast(attrs, [:patient_id, :scheduled_at, :status, :reason])
    |> validate_required([:patient_id, :scheduled_at])
    |> validate_inclusion(:status, @statuses)
    |> update_change(:scheduled_at, &to_utc_seconds/1)
    |> foreign_key_constraint(:patient_id)
  end

  # `:utc_datetime` requires whole-second UTC datetimes; GraphQL datetime
  # inputs may carry sub-second precision and non-UTC offsets.
  defp to_utc_seconds(%DateTime{} = dt) do
    dt = if dt.offset == 0, do: dt, else: DateTime.shift_zone!(dt, "Etc/UTC")
    DateTime.truncate(dt, :second)
  end

  defp to_utc_seconds(other), do: other
end
