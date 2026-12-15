defmodule CarePulse.Reports.Storage.Memory do
  @moduledoc """
  GenServer-backed in-memory implementation of `CarePulse.Reports.Storage`.

  Used by the test suite and local development; objects live in a plain map
  keyed by `{bucket, key}` and disappear when the process dies.
  """

  use GenServer

  @behaviour CarePulse.Reports.Storage

  def start_link(opts \\ []) do
    case GenServer.whereis(__MODULE__) do
      nil -> GenServer.start_link(__MODULE__, opts, name: __MODULE__)
      pid -> {:ok, pid}
    end
  end

  @impl true
  def put_object(bucket, key, body) do
    GenServer.call(__MODULE__, {:put_object, bucket, key, body})
  end

  @impl true
  def get_object(bucket, key) do
    GenServer.call(__MODULE__, {:get_object, bucket, key})
  end

  # ------------------------------------------------------------------
  # GenServer callbacks
  # ------------------------------------------------------------------

  @impl true
  def init(_opts) do
    {:ok, %{objects: %{}}}
  end

  @impl true
  def handle_call({:put_object, bucket, key, body}, _from, state) do
    {:reply, :ok, %{state | objects: Map.put(state.objects, {bucket, key}, body)}}
  end

  def handle_call({:get_object, bucket, key}, _from, state) do
    case Map.fetch(state.objects, {bucket, key}) do
      {:ok, body} -> {:reply, {:ok, body}, state}
      :error -> {:reply, {:error, :not_found}, state}
    end
  end
end
