defmodule CarePulse.Patients.Patient do
  @moduledoc """
  A patient under care. `mrn` is the clinic's unique medical record number.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "patients" do
    field :name, :string
    field :date_of_birth, :date
    field :mrn, :string
    field :phone, :string
    field :notes, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(patient, attrs) do
    patient
    |> cast(attrs, [:name, :date_of_birth, :mrn, :phone, :notes])
    |> validate_required([:name, :mrn])
    |> unique_constraint(:mrn)
  end
end
