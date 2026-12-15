defmodule CarePulse.Kafka.Consumer do
  @moduledoc """
  Kafka consumer group subscriber for raw vitals events (`vitals.raw`).

  Started by `CarePulse.Application` only when `kafka_enabled` is on. Each
  message carries `{"patient_id": ..., "recorded_at": ..., "metrics": {...}}`;
  the body is handed to `CarePulse.Vitals.ingest_event/1`, the same pure
  pipeline the GraphQL mutation uses. A malformed message is logged and
  acknowledged (poison-message discard) so the group never stalls.

  The child spec also starts the underlying `:brod` client, so both the
  consumer and the `CarePulse.Kafka.Publisher` share one connection set.
  """

  require Logger

  @behaviour :brod_group_subscriber

  @client CarePulse.Kafka
  @group_id Application.compile_env(:care_pulse, :kafka_group_id, "care_pulse_vitals_consumer")
  @topics Application.compile_env(:care_pulse, :kafka_topics, ["vitals.raw"])

  @doc "Child spec: starts the :brod client plus the group subscriber process."
  def child_spec(opts \\ []) do
    %{
      id: __MODULE__,
      start: {__MODULE__, :start_link, [opts]},
      type: :worker,
      restart: :permanent,
      shutdown: 5_000
    }
  end

  def start_link(opts \\ []) do
    case :brod.start_link_client(@client, brokers(), client_config()) do
      {:ok, _pid} -> :ok
      {:error, {:already_started, _pid}} -> :ok
      {:error, reason} -> Logger.error("brod client start failed: #{inspect(reason)}")
    end

    consumer_config = [
      begin_offset: Application.get_env(:care_pulse, :kafka_begin_offset, :earliest)
    ]

    group_config = []

    with {:ok, pid} <-
           :brod.start_link_group_subscriber(@client, @group_id, topics(), consumer_config, group_config, __MODULE__, []) do
      {:ok, pid}
    end
  end

  defp client_config do
    []
  end

  defp brokers do
    Application.get_env(:care_pulse, :kafka_brokers, "localhost:9092")
    |> String.split(",")
    |> Enum.map(fn host_port ->
      [host, port] = String.split(host_port, ":")
      {String.to_charlist(host), String.to_integer(port)}
    end)
  end

  defp topics, do: @topics

  # ------------------------------------------------------------------
  # :brod_group_subscriber callbacks (v1)
  # ------------------------------------------------------------------

  @impl true
  def init(_group_id, _init_info) do
    {:ok, %{}}
  end

  @impl true
  def handle_message(topic, partition, message, state) do
    value = Map.get(message, :value, "")

    case Jason.decode(value) do
      {:ok, event} ->
        case CarePulse.Vitals.ingest_event(event) do
          {:ok, _vitals, _alert} ->
            log_debug(topic, partition, "ingested")
            {:ok, :ack, state}

          {:error, changeset} ->
            Logger.warning(
              "kafka consumer: invalid vitals event on #{topic}/#{partition}: " <>
                inspect(Ecto.Changeset.traverse_errors(changeset, fn {msg, _opts} -> msg end))
            )

            # Invalid payloads are client errors — acknowledge and move on.
            {:ok, :ack, state}
        end

      {:error, _reason} ->
        Logger.warning("kafka consumer: discarded malformed JSON on #{topic}/#{partition}")
        {:ok, :ack, state}
    end
  end

  defp log_debug(topic, partition, action) do
    Logger.debug("kafka consumer: #{action} message on #{topic}/#{partition}")
  end
end
