defmodule CarePulse.Repo.Migrations.CreateCareReports do
  use Ecto.Migration

  def change do
    create table(:care_reports) do
      add :status, :string, null: false, default: "requested"
      add :payload, :map
      add :patient_id, references(:patients, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:care_reports, [:patient_id, :status])
    create index(:care_reports, [:status])
  end
end
