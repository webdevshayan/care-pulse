defmodule CarePulse.Reports.Queue.SQS do
  @moduledoc """
  SQS implementation of `CarePulse.Reports.Queue` (via ExAws). The queue URL
  comes from the `sqs_queue_url` key of the `:care_pulse` application
  environment (set from `SQS_QUEUE_URL` in config/runtime.exs). Messages carry
  the JSON body `{"report_id": <id>}`.
  """

  @behaviour CarePulse.Reports.Queue

  @impl true
  def enqueue(report) do
    with {:ok, url} <- require_queue_url(),
         {:ok, _response} <-
           ExAws.request(ExAws.SQS.send_message(url, Jason.encode!(%{report_id: report.id}))) do
      {:ok, :enqueued}
    end
  end

  @impl true
  def receive_message do
    with {:ok, url} <- require_queue_url(),
         {:ok, response} <-
           ExAws.request(ExAws.SQS.receive_message(url, max_number_of_messages: 1)) do
      {:ok, parse_messages(response)}
    end
  end

  @impl true
  def delete_message(receipt_handle) do
    with {:ok, url} <- require_queue_url(),
         {:ok, _response} <- ExAws.request(ExAws.SQS.delete_message(url, receipt_handle)) do
      :ok
    end
  end

  defp require_queue_url do
    case Application.get_env(:care_pulse, :sqs_queue_url) do
      nil -> {:error, :queue_not_configured}
      url -> {:ok, url}
    end
  end

  defp parse_messages(%{body: %{"Messages" => messages}}) when is_list(messages) do
    Enum.map(messages, fn message ->
      %{
        body: Map.get(message, "Body"),
        receipt_handle: Map.get(message, "ReceiptHandle")
      }
    end)
  end

  defp parse_messages(_response), do: []
end
