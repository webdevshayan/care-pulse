defmodule CarePulse.DataCase do
  @moduledoc """
  Shared ExUnit case for repository-backed tests. Wraps every test in the
  SQL sandbox so each test sees a clean database.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      alias CarePulse.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import CarePulse.DataCase
      import CarePulse.Support.Factory
    end
  end

  setup tags do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(CarePulse.Repo, shared: not tags[:async] == false)
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)

    :ok
  end

  @doc """
  Subscribes the test process to a Phoenix.PubSub topic and returns the topic.
  """
  def subscribe(topic) do
    Phoenix.PubSub.subscribe(CarePulse.PubSub, topic)
    topic
  end

  @doc """
  Returns a map of field => errors from a changeset (the classic Phoenix
  `errors_on/1` helper).
  """
  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Enum.reduce(opts, message, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
