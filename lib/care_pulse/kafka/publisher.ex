defmodule CarePulse.Kafka.Publisher do
  @moduledoc """
  Publishes normalized vitals events to Kafka (`vitals.ingested` by default).

  - Disabled mode (`kafka_enabled: false`, the default in dev/test): publish is
    a safe no-op that returns `{:ok, :disabled}` — the vitals pipeline never
    fails because Kafka is absent.
  - Enabled mode: produces synchronously to partition 0 through the `:brod`
    client named `CarePulse.Kafka` (started by `CarePulse.Kafka.Consumer`'s
    child spec when Kafka ingestion is enabled).
  """

  require Logger

  @client CarePulse.Kafka

  @doc """
  Publishes `payload` (a JSON-encodable map) keyed by `patient_id`. Returns
  `{:ok, :published}` | `{:ok, :disabled}` | `{:error, term()}`.
  """
  @spec publish(term(), map()) :: {:ok, :published} | {:ok, :disabled} | {:error, term()}
  def publish(patient_id, payload) when is_map(payload) do
    if Application.get_env(:care_pulse, :kafka_enabled, false) do
      topic = Application.get_env(:care_pulse, :kafka_publisher_topic, "vitals.ingested")
      body = Jason.encode!(payload)

      case :brod.produce_sync(@client, topic, 0, to_string(patient_id), body) do
        :ok ->
          {:ok, :published}

        {:error, reason} ->
          Logger.warning("kafka publisher: produce to #{topic} failed: #{inspect(reason)}")
          {:error, reason}
      end
    else
      {:ok, :disabled}
    end
  end

  def publish(_patient_id, _payload), do: {:error, :invalid_payload}
end
