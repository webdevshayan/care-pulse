defmodule CarePulse.Vitals do
  @moduledoc """
  Vitals ingestion.

  `ingest_event/1` is the single entry point used by both the Kafka consumer
  (`vitals.raw` topic) and the `recordVitals` GraphQL mutation. It validates
  the event, stores the reading, evaluates the threshold rules
  (`CarePulse.Vitals.Rules`), persists any clinical alert, fans the event out
  over PubSub/Absinthe subscriptions and republishes the normalized reading
  to the `vitals.ingested` Kafka topic.
  """

  import Ecto.Query

  alias CarePulse.Events
  alias CarePulse.Kafka.Publisher
  alias CarePulse.Patients
  alias CarePulse.Repo
  alias CarePulse.Vitals.Rules
  alias CarePulse.Vitals.Vital

  @doc """
  Ingests a vitals event:

      %{
        "patient_id" => 1,
        "recorded_at" => "2026-03-01T09:00:00Z",
        "metrics" => %{"heart_rate" => 72, "spo2" => 97, "temperature" => 36.8}
      }

  Returns `{:ok, vitals, alert}` where `alert` is the persisted
  `%CarePulse.Alerts.Alert{}` when a threshold was breached (nil otherwise),
  or `{:error, changeset}` for invalid input.
  """
  @spec ingest_event(map()) :: {:ok, Vital.t(), CarePulse.Alerts.Alert.t() | nil} | {:error, Ecto.Changeset.t()}
  def ingest_event(event) when is_map(event) do
    case normalize(event) do
      {:ok, attrs} ->
        changeset = Vital.changeset(%Vital{}, attrs)
        persist(changeset)

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def ingest_event(_other), do: {:error, Vital.changeset(%Vital{}, %{})}

  @doc "Lists the most recent readings for a patient, newest first."
  def recent_for_patient(patient_id, limit \\ 100) do
    query =
      from(v in Vital,
        where: v.patient_id == ^patient_id,
        order_by: [desc: v.recorded_at, desc: v.id],
        limit: ^limit
      )

    Repo.all(query)
  end

  @doc "Count of vitals readings stored for the given patient."
  def count_for_patient(patient_id) do
    Repo.aggregate(from(v in Vital, where: v.patient_id == ^patient_id), :count, :id)
  end

  # ------------------------------------------------------------------
  # Ingestion pipeline
  # ------------------------------------------------------------------

  defp persist(changeset) do
    case patient_exists?(changeset) do
      {:ok, patient_id} ->
        with {:ok, vitals} <- Repo.insert(changeset) do
          alert = evaluate_and_store_alert(vitals, patient_id)
          fan_out(vitals, alert)
          publish_kafka_event(vitals)
          {:ok, vitals, alert}
        end

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  defp patient_exists?(changeset) do
    case Ecto.Changeset.get_field(changeset, :patient_id) do
      nil ->
        {:error, Ecto.Changeset.add_error(changeset, :patient_id, "is required")}

      patient_id ->
        case Patients.get_patient(patient_id) do
          nil ->
            {:error, Ecto.Changeset.add_error(changeset, :patient_id, "does not exist")}

          _patient ->
            {:ok, patient_id}
        end
    end
  end

  defp evaluate_and_store_alert(vitals, patient_id) do
    case Rules.evaluate(%{heart_rate: vitals.heart_rate, spo2: vitals.spo2}) do
      nil ->
        nil

      %Rules.Alert{} = rule_alert ->
        {:ok, alert} =
          CarePulse.Alerts.create(%{
            "patient_id" => patient_id,
            "severity" => Atom.to_string(rule_alert.severity),
            "message" => rule_alert.message
          })

        alert
    end
  end

  defp fan_out(vitals, alert) do
    patient_topic = "vitals:patient:" <> Integer.to_string(vitals.patient_id)
    Events.broadcast([patient_topic, "vitals:lobby"], :vitals_recorded, vitals_event(vitals))

    case alert do
      nil ->
        :ok

      alert ->
        alert_topics = [
          "alerts:lobby",
          "alerts:patient:" <> Integer.to_string(alert.patient_id)
        ]

        Events.broadcast(alert_topics, :alert_created, alert_event(alert))
    end
  end

  defp publish_kafka_event(vitals) do
    Publisher.publish(vitals.patient_id, %{
      "patient_id" => vitals.patient_id,
      "recorded_at" => DateTime.to_iso8601(vitals.recorded_at),
      "metrics" => %{
        "heart_rate" => vitals.heart_rate,
        "spo2" => vitals.spo2,
        "temperature" => vitals.temperature
      }
    })

    :ok
  end

  # ------------------------------------------------------------------
  # Event normalization
  # ------------------------------------------------------------------

  defp normalize(%{"patient_id" => patient_id, "recorded_at" => recorded_at} = event)
       when not is_nil(patient_id) and not is_nil(recorded_at) do
    metrics = event["metrics"] || %{}

    case parse_recorded_at(recorded_at) do
      {:ok, datetime} ->
        {:ok,
         %{
           "patient_id" => patient_id,
           "recorded_at" => datetime,
           "heart_rate" => metrics["heart_rate"],
           "spo2" => metrics["spo2"],
           "temperature" => metrics["temperature"]
         }}

      {:error, :invalid_recorded_at} ->
        {:error, invalid_recorded_at_changeset()}
    end
  end

  defp normalize(_event), do: {:error, missing_fields_changeset()}

  defp parse_recorded_at(%DateTime{} = datetime), do: {:ok, datetime}
  defp parse_recorded_at(recorded_at) when is_binary(recorded_at) do
    case DateTime.from_iso8601(recorded_at) do
      {:ok, datetime, _offset} -> {:ok, datetime}
      {:error, _reason} -> {:error, :invalid_recorded_at}
    end
  end

  defp parse_recorded_at(_other), do: {:error, :invalid_recorded_at}

  defp invalid_recorded_at_changeset do
    Vital.changeset(%Vital{}, %{})
    |> Ecto.Changeset.add_error(:recorded_at, "is not a valid ISO-8601 datetime")
  end

  defp missing_fields_changeset do
    Vital.changeset(%Vital{}, %{})
    |> Ecto.Changeset.add_error(:patient_id, "is required")
    |> Ecto.Changeset.add_error(:recorded_at, "is required")
  end

  defp vitals_event(vitals) do
    %{
      id: vitals.id,
      patient_id: vitals.patient_id,
      recorded_at: vitals.recorded_at,
      heart_rate: vitals.heart_rate,
      spo2: vitals.spo2,
      temperature: vitals.temperature,
      inserted_at: vitals.inserted_at
    }
  end

  defp alert_event(alert) do
    %{
      id: alert.id,
      patient_id: alert.patient_id,
      severity: alert.severity,
      message: alert.message,
      acknowledged_at: alert.acknowledged_at,
      inserted_at: alert.inserted_at
    }
  end
end
