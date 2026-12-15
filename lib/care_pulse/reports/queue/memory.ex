defmodule CarePulse.Reports.Queue.Memory do
  @moduledoc """
  GenServer-backed in-memory implementation of `CarePulse.Reports.Queue`.

  Used by the test suite and local development so the full report pipeline
  (enqueue → poll → process → delete) runs without AWS SQS.
  """

  use GenServer

  @behaviour CarePulse.Reports.Queue

  def start_link(opts \\ []) do
    case GenServer.whereis(__MODULE__) do
      nil -> GenServer.start_link(__MODULE__, opts, name: __MODULE__)
      pid -> {:ok, pid}
    end
  end

  @impl true
  def enqueue(report) do
    GenServer.call(__MODULE__, {:enqueue, Jason.encode!(%{report_id: report.id})})
    {:ok, :enqueued}
  end

  @impl true
  def receive_message do
    case GenServer.call(__MODULE__, :receive_message) do
      :empty -> {:ok, []}
      {:ok, message} -> {:ok, [message]}
    end
  end

  @impl true
  def delete_message(receipt_handle) do
    GenServer.call(__MODULE__, {:delete_message, receipt_handle})
  end

  # ------------------------------------------------------------------
  # GenServer callbacks
  # ------------------------------------------------------------------

  @impl true
  def init(_opts) do
    {:ok, %{pending: :queue.new(), inflight: %{}, counter: 0}}
  end

  @impl true
  def handle_call({:enqueue, body}, _from, state) do
    {:reply, :ok, %{state | pending: :queue.in(body, state.pending)}}
  end

  def handle_call(:receive_message, _from, state) do
    case :queue.out(state.pending) do
      {:empty, _pending} ->
        {:reply, :empty, state}

      {{:value, body}, pending} ->
        handle = "memory-" <> Integer.to_string(state.counter + 1)

        {:reply, {:ok, %{body: body, receipt_handle: handle}},
         %{
           state
           | pending: pending,
             inflight: Map.put(state.inflight, handle, body),
             counter: state.counter + 1
         }}
    end
  end

  def handle_call({:delete_message, receipt_handle}, _from, state) do
    {:reply, :ok, %{state | inflight: Map.delete(state.inflight, receipt_handle)}}
  end
end
