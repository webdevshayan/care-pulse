defmodule CarePulse.Events do
  @moduledoc """
  Event fan-out helper.

  Every domain event is delivered on two channels:

    1. A raw `Phoenix.PubSub` broadcast of `{event_name, payload}` on each
       topic — consumed by internal listeners and asserted in tests.
    2. `Absinthe.Subscription.publish/3` on the same topics, which drives the
       GraphQL subscriptions declared in `CarePulseWeb.Schema`
       (`alertCreated`, `vitalsRecorded`, `appointmentChanged`).
  """

  @pubsub CarePulse.PubSub
  # The Absinthe subscription registry is started with the endpoint module
  # (see CarePulse.Application); publish must target the same module.
  @subscription_pubsub CarePulseWeb.Endpoint

  @doc """
  Broadcasts `{event, payload}` on each topic in `topics` and pushes it to
  any matching Absinthe subscription documents.
  """
  @spec broadcast([String.t()] | String.t(), atom(), map()) :: :ok
  def broadcast(topics, event, payload) when is_list(topics) do
    Enum.each(topics, fn topic ->
      Phoenix.PubSub.broadcast(@pubsub, topic, {event, payload})
      publish_subscription(topic, event, payload)
    end)

    :ok
  end

  def broadcast(topic, event, payload) when is_binary(topic) do
    broadcast([topic], event, payload)
  end

  # `Absinthe.Subscription.publish/3` is a no-op when no subscription document
  # is registered for the topic. The rescue keeps events flowing even if the
  # subscription registry has not been started (e.g. minimal embedded setups).
  defp publish_subscription(topic, event, payload) do
    Absinthe.Subscription.publish(@subscription_pubsub, topic, %{event => payload})
  rescue
    _exception -> :ok
  end
end
