defmodule CarePulseWeb.Schema.Resolvers.Reports do
  @moduledoc "Care-report resolvers."

  alias CarePulse.Reports

  def request(_parent, %{patient_id: patient_id}, _info) do
    case Reports.request(patient_id) do
      {:ok, report} ->
        {:ok, report}

      {:error, :patient_not_found} ->
        {:error, %{message: "Patient not found.", code: :not_found}}

      {:error, changeset} when is_struct(changeset, Ecto.Changeset) ->
        {:error, CarePulseWeb.Schema.Resolvers.Patients.changeset_errors(changeset)}
    end
  end
end
