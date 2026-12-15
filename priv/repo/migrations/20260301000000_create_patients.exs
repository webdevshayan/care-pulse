defmodule CarePulse.Repo.Migrations.CreatePatients do
  use Ecto.Migration

  def change do
    create table(:patients) do
      add :name, :string, null: false
      add :date_of_birth, :date
      add :mrn, :string, null: false
      add :phone, :string
      add :notes, :text

      timestamps(type: :utc_datetime)
    end

    create unique_index(:patients, [:mrn])
    create index(:patients, [:name])
  end
end
