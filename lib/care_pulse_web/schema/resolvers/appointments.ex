defmodule CarePulseWeb.Schema.Resolvers.Appointments do
  @moduledoc "Scheduling resolvers."

  alias CarePulse.Appointments

  def by_day(_parent, %{date: date}, _info) do
    {:ok, Appointments.by_day(date)}
  end

  def schedule(_parent, args, _info) do
    attrs = %{
      "scheduled_at" => args[:scheduled_at],
      "reason" => args[:reason]
    }

    case Appointments.schedule(attrs, args.patient_id) do
      {:ok, appointment} ->
        {:ok, appointment}

      {:error, :patient_not_found} ->
        {:error, %{message: "Patient not found.", code: :not_found}}

      {:error, changeset} ->
        {:error, CarePulseWeb.Schema.Resolvers.Patients.changeset_errors(changeset)}
    end
  end

  def cancel(_parent, %{id: id}, _info), do: state_change(id, "cancelled")
  def complete(_parent, %{id: id}, _info), do: state_change(id, "completed")

  defp state_change(id, status) do
    case (if status == "cancelled", do: Appointments.cancel(id), else: Appointments.complete(id)) do
      {:ok, appointment} ->
        {:ok, appointment}

      {:error, :not_found} ->
        {:error, %{message: "Appointment not found.", code: :not_found}}

      {:error, changeset} ->
        {:error, CarePulseWeb.Schema.Resolvers.Patients.changeset_errors(changeset)}
    end
  end
end
