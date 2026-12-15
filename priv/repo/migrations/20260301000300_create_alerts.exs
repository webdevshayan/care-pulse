defmodule CarePulse.Repo.Migrations.CreateAlerts do
  use Ecto.Migration

  def change do
    create table(:alerts) do
      add :severity, :string, null: false
      add :message, :text, null: false
      add :acknowledged_at, :utc_datetime
      add :patient_id, references(:patients, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:alerts, [:patient_id, :acknowledged_at])
    create index(:alerts, [:severity])
  end
end
