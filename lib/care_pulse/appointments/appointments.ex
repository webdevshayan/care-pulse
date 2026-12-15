defmodule CarePulse.Appointments do
  @moduledoc """
  Scheduling context for appointments. Every state change broadcasts an
  `appointment_changed` event (see `CarePulse.Events`).
  """

  import Ecto.Query

  alias CarePulse.Appointments.Appointment
  alias CarePulse.Events
  alias CarePulse.Patients
  alias CarePulse.Repo

  @day_seconds 86_400

  @doc """
  Lists the appointments scheduled on the given UTC calendar day (a
  `%Date{}` or an ISO-8601 string such as `"2026-03-01"`), ordered by time.
  """
  def by_day(%Date{} = date), do: day_query(date) |> Repo.all()

  def by_day(date) when is_binary(date) do
    case Date.from_iso8601(date) do
      {:ok, parsed} -> by_day(parsed)
      {:error, _} -> []
    end
  end

  def by_day(_invalid), do: []

  @doc """
  Schedules a new appointment for `patient_id`. Returns
  `{:ok, appointment}` | `{:error, changeset}`.
  """
  def schedule(attrs, patient_id) do
    with {:ok, patient} <- fetch_patient(patient_id) do
      %Appointment{}
      |> Appointment.changeset(Map.put(attrs, "patient_id", patient.id))
      |> Repo.insert()
      |> broadcast_result(:appointment_changed)
    end
  end

  @doc "Marks an appointment (by id) as cancelled."
  def cancel(id) do
    change_status(id, "cancelled")
  end

  @doc "Marks an appointment (by id) as completed."
  def complete(id) do
    change_status(id, "completed")
  end

  @doc "Lists the appointments of a patient, newest first (max #{100} rows by default)."
  def list_for_patient(patient_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, 100)

    query =
      from(a in Appointment,
        where: a.patient_id == ^patient_id,
        order_by: [desc: a.scheduled_at, desc: a.id],
        limit: ^limit
      )

    Repo.all(query)
  end

  @doc "Number of appointments scheduled on the given day."
  def count_for_day(%Date{} = date) do
    day_query(date) |> Repo.aggregate(:count, :id)
  end

  defp change_status(id, status) do
    appointment = Repo.get(Appointment, id)

    case appointment do
      nil ->
        {:error, :not_found}

      appointment ->
        appointment
        |> Appointment.changeset(%{"status" => status})
        |> Repo.update()
        |> broadcast_result(:appointment_changed)
    end
  end

  defp fetch_patient(patient_id) do
    case Patients.get_patient(patient_id) do
      nil -> {:error, :patient_not_found}
      patient -> {:ok, patient}
    end
  end

  defp day_query(date) do
    start = DateTime.new!(date, ~T[00:00:00], "Etc/UTC") |> DateTime.truncate(:second)
    finish = DateTime.add(start, @day_seconds, :second)

    from(a in Appointment,
      where: a.scheduled_at >= ^start and a.scheduled_at < ^finish,
      order_by: [asc: a.scheduled_at, asc: a.id]
    )
  end

  defp broadcast_result({:ok, appointment} = result, event) do
    Events.broadcast(appointment_topics(appointment), event, appointment_event(appointment))
    result
  end

  defp broadcast_result(other, _event), do: other

  defp appointment_topics(appointment) do
    [
      "appointments:lobby",
      "appointments:patient:" <> Integer.to_string(appointment.patient_id)
    ]
  end

  defp appointment_event(appointment) do
    %{
      id: appointment.id,
      patient_id: appointment.patient_id,
      scheduled_at: appointment.scheduled_at,
      status: appointment.status,
      reason: appointment.reason,
      inserted_at: appointment.inserted_at
    }
  end
end
