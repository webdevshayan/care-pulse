defmodule CarePulse.Reports do
  @moduledoc """
  Async care-report pipeline.

  `request/2` creates a report row and enqueues `{"report_id": id}` on the
  configured queue (SQS in production, memory in tests). The long-poll worker
  (`CarePulse.Reports.Worker`) picks messages up, and `process/1` collects the
  patient's data, builds the summary with the pure `build_summary/2`,
  uploads it to storage and marks the report ready.
  """

  require Logger

  import Ecto.Query

  alias CarePulse.Appointments
  alias CarePulse.Patients
  alias CarePulse.Repo
  alias CarePulse.Reports.CareReport
  alias CarePulse.Reports.Queue
  alias CarePulse.Reports.Storage
  alias CarePulse.Vitals

  @doc """
  Requests a care report for `patient_id`. When the queue integration is
  enabled the row is created with status `"requested"` and enqueued; when it
  is disabled the row is marked `"queued"` (local/demo mode). Returns
  `{:ok, report}` | `{:error, :patient_not_found}` | `{:error, changeset}`.
  """
  def request(patient_id, _opts \\ []) do
    case Patients.get_patient(patient_id) do
      nil ->
        {:error, :patient_not_found}

      _patient ->
        %CareReport{}
        |> CareReport.changeset(%{"patient_id" => patient_id, "status" => "requested"})
        |> Repo.insert()
        |> enqueue_result()
    end
  end

  @doc """
  Builds a report for a `patient` and uploads it to storage.

  Returns `{:ok, ready_report}` or `{:error, reason}`; the report row is
  marked `"failed"` on any processing error so the worker never crashes.
  """
  def process(report_id) do
    try do
      do_process(get_report!(report_id))
    rescue
      exception ->
        Logger.error(
          "care report #{inspect(report_id)} processing failed: #{Exception.message(exception)}"
        )

        mark_failed_quietly(report_id)
        {:error, exception}
    end
  end

  @doc """
  Pure summary builder.

  Takes `%{patient: %{name: ...}, appointments: [%{status: ..., scheduled_at: ...}],
  vitals: [%{heart_rate: ..., spo2: ..., recorded_at: ...}]}` (plus a `now`
  `DateTime` for the generated_at stamp) and returns:

      %{
        patient_name: String.t() | nil,
        total_appointments: integer(),
        completed_appointments: integer(),
        avg_heart_rate: float() | nil,   # mean over readings that carry a heart rate
        min_spo2: integer() | nil,
        generated_at: DateTime.t()
      }
  """
  def build_summary(input) do
    build_summary(input, DateTime.utc_now() |> DateTime.truncate(:second))
  end

  def build_summary(input, %DateTime{} = now) do
    input = normalize_keys(input)
    appointments = Map.get(input, :appointments, [])
    vitals = Map.get(input, :vitals, [])
    patient = Map.get(input, :patient, %{})

    %{
      patient_name: Map.get(patient, :name),
      total_appointments: length(appointments),
      completed_appointments: Enum.count(appointments, &(&1.status == "completed")),
      avg_heart_rate: average_heart_rate(vitals),
      min_spo2: minimum_spo2(vitals),
      generated_at: now
    }
  end

  @doc "Returns a report by id, or nil."
  def get_care_report(id), do: Repo.get(CareReport, id)

  @doc "Returns a report by id; raises `Ecto.NoResultsError` when missing."
  def get_report!(id), do: Repo.get!(CareReport, id)

  @doc "Count of reports with status \"ready\"."
  def count_ready do
    Repo.aggregate(from_ready(), :count, :id)
  end

  @doc "Query for ready reports (newest first)."
  def ready do
    from_ready()
  end

  # ------------------------------------------------------------------
  # Internal pipeline
  # ------------------------------------------------------------------

  defp do_process(report) do
    summary = build_summary(collect_inputs(report), now())
    body = Jason.encode!(summary)
    bucket = Application.get_env(:care_pulse, :s3_bucket)
    key = "reports/#{report.id}.json"

    case Storage.resolve().put_object(bucket, key, body) do
      :ok ->
        {:ok, ready} =
          update_report(report, %{"status" => "ready", "payload" => summary})

        Phoenix.PubSub.broadcast(CarePulse.PubSub, "reports", {:report_ready, report_event(ready)})
        {:ok, ready}

      {:error, reason} ->
        Logger.warning("care report #{report.id} upload failed: #{inspect(reason)}")
        mark_failed(report)
        {:error, {:storage, reason}}
    end
  end

  defp collect_inputs(report) do
    patient = Patients.get_patient!(report.patient_id)
    appointments = Appointments.list_for_patient(patient.id, limit: 100)
    vitals = Vitals.recent_for_patient(patient.id, 100)

    %{
      patient: %{name: patient.name},
      appointments:
        Enum.map(appointments, fn appointment ->
          %{status: appointment.status, scheduled_at: appointment.scheduled_at}
        end),
      vitals:
        Enum.map(vitals, fn vital ->
          %{heart_rate: vital.heart_rate, spo2: vital.spo2, recorded_at: vital.recorded_at}
        end)
    }
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)

  defp enqueue_result({:ok, report} = result) do
    case Queue.resolve().enqueue(report) do
      {:ok, :enqueued} ->
        result

      {:ok, :disabled} ->
        {:ok, update_report!(report, %{"status" => "queued"})}

      {:error, reason} ->
        Logger.warning("care report #{report.id} could not be enqueued: #{inspect(reason)}")
        {:ok, update_report!(report, %{"status" => "failed"})}
    end
  end

  defp enqueue_result(other), do: other

  defp update_report(report, attrs) do
    report
    |> CareReport.changeset(attrs)
    |> Repo.update()
  end

  defp update_report!(report, attrs) do
    report
    |> CareReport.changeset(attrs)
    |> Repo.update!()
  end

  defp mark_failed(report) do
    update_report!(report, %{"status" => "failed"})
    :ok
  rescue
    _exception -> :ok
  end

  defp mark_failed_quietly(report_id) do
    case get_care_report(report_id) do
      nil -> :ok
      report -> mark_failed(report)
    end
  end

  defp from_ready do
    from(r in CareReport,
      where: r.status == "ready",
      order_by: [desc: r.inserted_at, desc: r.id]
    )
  end

  defp average_heart_rate(vitals) do
    rates =
      for vital <- vitals,
          rate = Map.get(vital, :heart_rate),
          is_number(rate) do
        rate
      end

    case rates do
      [] -> nil
      rates -> Enum.sum(rates) / length(rates)
    end
  end

  defp minimum_spo2(vitals) do
    readings =
      for vital <- vitals,
          spo2 = Map.get(vital, :spo2),
          is_number(spo2) do
        spo2
      end

    case readings do
      [] -> nil
      readings -> Enum.min(readings)
    end
  end

  # Accepts atom- or string-keyed inputs (Kafka events are string-keyed,
  # internal callers are atom-keyed) and normalizes recursively to atoms.
  defp normalize_keys(%_{} = struct), do: struct

  defp normalize_keys(map) when is_map(map) do
    Map.new(map, fn {key, value} -> {key_atom(key), normalize_keys(value)} end)
  end

  defp normalize_keys(list) when is_list(list), do: Enum.map(list, &normalize_keys/1)
  defp normalize_keys(other), do: other

  defp key_atom(key) when is_atom(key), do: key
  defp key_atom(key) when is_binary(key), do: String.to_atom(key)
  defp key_atom(key), do: key

  defp report_event(report) do
    %{
      id: report.id,
      patient_id: report.patient_id,
      status: report.status,
      payload: report.payload,
      inserted_at: report.inserted_at
    }
  end
end
