defmodule CarePulse.Repo.Migrations.CreateVitals do
  use Ecto.Migration

  def change do
    create table(:vitals) do
      add :recorded_at, :utc_datetime, null: false
      add :heart_rate, :integer
      add :spo2, :integer
      add :temperature, :float
      add :patient_id, references(:patients, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:vitals, [:patient_id, :recorded_at])
  end
end
