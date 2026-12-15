defmodule CarePulse.Application do
  @moduledoc """
  Care Pulse application supervision tree.

  Kafka ingestion (`CarePulse.Kafka.Consumer`) and the async report worker
  (`CarePulse.Reports.Worker`) are only started when the corresponding
  `kafka_enabled` / `reports_enabled` flags are on, so the application boots
  (and the test suite runs) without Kafka, SQS or S3 infrastructure.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        CarePulse.Repo,
        {Phoenix.PubSub, name: CarePulse.PubSub},
        CarePulseWeb.Endpoint,
        # absinthe_phoenix ~> 2.1: the subscription registry hangs off the
        # endpoint module (it delegates node_name/0 to the endpoint's PubSub).
        {Absinthe.Subscription, pubsub: CarePulseWeb.Endpoint}
      ] ++ optional_children()

    Supervisor.start_link(children, strategy: :one_for_one, name: CarePulse.Supervisor)
  end

  defp optional_children do
    [
      {Application.get_env(:care_pulse, :kafka_enabled, false), CarePulse.Kafka.Consumer},
      {Application.get_env(:care_pulse, :reports_enabled, false), CarePulse.Reports.Worker}
    ]
    |> Enum.filter(fn {enabled?, _child} -> enabled? end)
    |> Enum.map(fn {_enabled?, child} -> child end)
  end
end
