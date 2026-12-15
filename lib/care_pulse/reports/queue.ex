defmodule CarePulse.Reports.Queue do
  @moduledoc """
  Behaviour for the care-report queue.

  The default adapter is `CarePulse.Reports.Queue.SQS` (AWS SQS via ExAws);
  `CarePulse.Reports.Queue.Memory` is a GenServer-backed queue used by the
  test suite and local development. The adapter is selected with the
  `:queue_adapter` key of the `:care_pulse` application environment.
  """

  alias CarePulse.Reports.CareReport

  @type message :: %{body: String.t(), receipt_handle: String.t()}

  @doc """
  Enqueues a report request carrying the report id. `{:ok, :disabled}` is
  returned by adapters when the queue integration is intentionally off.
  """
  @callback enqueue(CareReport.t()) :: {:ok, :enqueued} | {:ok, :disabled} | {:error, term()}

  @doc """
  Long-poll for the next message. Returns `{:ok, [message]}` (empty list when
  nothing is available) or `{:error, term()}`.
  """
  @callback receive_message() :: {:ok, [message()]} | {:error, term()}

  @doc "Deletes a processed message so it is not redelivered."
  @callback delete_message(String.t()) :: :ok | {:error, term()}

  @doc "Returns the configured queue adapter module."
  @spec resolve() :: module()
  def resolve do
    Application.get_env(:care_pulse, :queue_adapter, CarePulse.Reports.Queue.SQS)
  end
end
