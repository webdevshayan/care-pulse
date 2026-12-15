defmodule CarePulseWeb.Schema.Resolvers.Alerts do
  @moduledoc """
  Alert resolvers plus the `recordVitals` mutation that funnels into the
  shared ingestion pipeline (`CarePulse.Vitals.ingest_event/1`).
  """

  alias CarePulse.Alerts
  alias CarePulse.Vitals
  alias CarePulseWeb.Schema.Resolvers.Patients

  def list(_parent, args, _info) do
    alerts =
      if args[:active_only] do
        Alerts.list_alerts(Alerts.active())
      else
        Alerts.list_alerts(Alerts.recent())
      end

    {:ok, alerts}
  end

  def record_vitals(_parent, args, _info) do
    event = %{
      "patient_id" => args.patient_id,
      "recorded_at" => args[:recorded_at],
      "metrics" => %{
        "heart_rate" => args[:heart_rate],
        "spo2" => args[:spo2],
        "temperature" => args[:temperature]
      }
    }

    case Vitals.ingest_event(event) do
      {:ok, _vitals, nil} ->
        {:ok, nil}

      {:ok, _vitals, alert} ->
        {:ok, alert}

      {:error, :patient_not_found} ->
        {:error, %{message: "Patient not found.", code: :not_found}}

      {:error, changeset} when is_struct(changeset, Ecto.Changeset) ->
        {:error, Patients.changeset_errors(changeset)}
    end
  end

  def acknowledge(_parent, %{id: id}, _info) do
    case Alerts.acknowledge(id) do
      {:ok, alert} ->
        {:ok, alert}

      {:error, :not_found} ->
        {:error, %{message: "Alert not found.", code: :not_found}}

      {:error, changeset} ->
        {:error, Patients.changeset_errors(changeset)}
    end
  end
end
