defmodule CarePulse.Repo.Migrations.CreateAppointments do
  use Ecto.Migration

  def change do
    create table(:appointments) do
      add :scheduled_at, :utc_datetime, null: false
      add :status, :string, null: false, default: "scheduled"
      add :reason, :string
      add :patient_id, references(:patients, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:appointments, [:patient_id, :scheduled_at])
    create index(:appointments, [:scheduled_at])
    create index(:appointments, [:status])
  end
end
