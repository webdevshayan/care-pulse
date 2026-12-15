defmodule CarePulse.Reports.Worker do
  @moduledoc """
  Long-poll worker for async care reports.

  Started only when `reports_enabled` is on. Every `reports_poll_interval_ms`
  (default 5s) it pulls one message from the configured queue
  (`CarePulse.Reports.Queue`), decodes `{"report_id": id}`, runs
  `CarePulse.Reports.process/1` and deletes the message on success. It never
  crashes the supervision tree: poll and processing errors are logged and the
  report row is marked `failed` instead.
  """

  use GenServer

  require Logger

  alias CarePulse.Reports
  alias CarePulse.Reports.Queue

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  # ------------------------------------------------------------------
  # GenServer callbacks
  # ------------------------------------------------------------------

  @impl true
  def init(_opts) do
    if Application.get_env(:care_pulse, :reports_enabled, false) do
      Process.send_after(self(), :poll, poll_interval())
      {:ok, %{}}
    else
      :ignore
    end
  end

  @impl true
  def handle_info(:poll, state) do
    poll_once()
    Process.send_after(self(), :poll, poll_interval())
    {:noreply, state}
  end

  # ------------------------------------------------------------------
  # Polling
  # ------------------------------------------------------------------

  defp poll_once do
    queue = Queue.resolve()

    case queue.receive_message() do
      {:ok, []} ->
        :ok

      {:ok, messages} when is_list(messages) ->
        Enum.each(messages, &handle_message(queue, &1))

      {:error, reason} ->
        Logger.warning("reports worker poll failed: #{inspect(reason)}")
    end
  end

  defp handle_message(queue, %{body: body, receipt_handle: receipt_handle}) do
    case decode_report_id(body) do
      {:ok, report_id} ->
        case Reports.process(report_id) do
          {:ok, _report} ->
            queue.delete_message(receipt_handle)

          {:error, reason} ->
            Logger.warning(
              "care report #{inspect(report_id)} failed (#{inspect(reason)}); " <>
                "message left in the queue for redelivery"
            )
        end

      :error ->
        # Poison message: discard it instead of looping on redelivery forever.
        Logger.warning("reports worker discarded malformed message: #{inspect(body)}")
        queue.delete_message(receipt_handle)
    end
  end

  defp handle_message(_queue, _other), do: :ok

  defp decode_report_id(body) do
    with {:ok, %{"report_id" => report_id}} <- Jason.decode(body) do
      normalize_report_id(report_id)
    else
      _other -> :error
    end
  end

  defp normalize_report_id(report_id) when is_integer(report_id), do: {:ok, report_id}

  defp normalize_report_id(report_id) when is_binary(report_id) do
    case Integer.parse(report_id) do
      {integer, ""} -> {:ok, integer}
      _other -> :error
    end
  end

  defp normalize_report_id(_other), do: :error

  defp poll_interval do
    Application.get_env(:care_pulse, :reports_poll_interval_ms, 5_000)
  end
end
