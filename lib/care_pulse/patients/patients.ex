defmodule CarePulse.Patients do
  @moduledoc """
  CRUD context for patients.
  """

  import Ecto.Query

  alias CarePulse.Patients.Patient
  alias CarePulse.Repo

  @max_limit 200

  @doc """
  Lists patients ordered by name, paginated with `:limit` (default 50, capped
  at #{@max_limit}) and `:offset` (default 0).
  """
  def list_patients(opts \\ []) do
    limit = opts |> Keyword.get(:limit, 50) |> clamp_limit()
    offset = opts |> Keyword.get(:offset, 0) |> max(0)

    query =
      from(p in Patient,
        order_by: [asc: p.name, asc: p.id],
        limit: ^limit,
        offset: ^offset
      )

    Repo.all(query)
  end

  @doc "Returns a patient by id, or nil when it does not exist."
  def get_patient(id), do: Repo.get(Patient, id)

  @doc "Returns a patient by id; raises `Ecto.NoResultsError` when missing."
  def get_patient!(id), do: Repo.get!(Patient, id)

  @doc "Count of all patients."
  def count do
    Repo.aggregate(from(p in Patient), :count, :id)
  end

  @doc """
  Creates a patient. Returns `{:ok, patient}` or `{:error, changeset}`.
  """
  def create_patient(attrs) do
    %Patient{}
    |> Patient.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a patient. Returns `{:ok, patient}` or `{:error, changeset}`.
  """
  def update_patient(%Patient{} = patient, attrs) do
    patient
    |> Patient.changeset(attrs)
    |> Repo.update()
  end

  defp clamp_limit(nil), do: 50
  defp clamp_limit(limit) when is_integer(limit) and limit > 0, do: min(limit, @max_limit)
  defp clamp_limit(_other), do: 50
end
