defmodule CarePulse.Reports.WorkerTest do
  # async: false — the memory queue is shared suite-wide; drain + serialize.
  use CarePulse.DataCase, async: false

  alias CarePulse.Reports
  alias CarePulse.Reports.Queue
  alias CarePulse.Reports.Storage

  setup do
    # Memory queue/storage adapters are configured in config/test.exs and
    # started once by test/test_helper.exs (shared across the whole suite).

    Application.put_env(:care_pulse, :s3_bucket, "care-pulse-test")
    # Re-assert the memory adapters each test: the storage-rejection test
    # below swaps them and ExUnit may interleave module execution.
    Application.put_env(:care_pulse, :queue_adapter, CarePulse.Reports.Queue.Memory)
    Application.put_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.Memory)

    on_exit(fn ->
      Application.delete_env(:care_pulse, :s3_bucket)
      Application.put_env(:care_pulse, :queue_adapter, CarePulse.Reports.Queue.Memory)
      Application.put_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.Memory)
    end)

    :ok
  end

  test "process/1 builds, uploads and marks the report ready", %{test: test} do
    patient = patient_fixture(%{"name" => Atom.to_string(test)})
    ingest_fixture(patient, normal_metrics())

    {:ok, report} = Reports.request(patient.id)

    assert report.status == "requested"

    assert {:ok, ready} = Reports.process(report.id)

    assert ready.status == "ready"
    assert ready.payload[:patient_name] == patient.name
    assert ready.payload[:total_appointments] == 0
    assert ready.payload[:min_spo2] == 98

    key = "reports/#{report.id}.json"
    assert {:ok, body} = Storage.resolve().get_object("care-pulse-test", key)
    assert Jason.decode!(body)["min_spo2"] == 98
  end

  test "process/1 marks the report failed when storage rejects the upload", %{test: test} do
    patient = patient_fixture(%{"name" => Atom.to_string(test)})
    {:ok, report} = Reports.request(patient.id)

    # No object store reachable: point the adapter at a broken module, then
    # restore so later tests (and concurrently running modules) are unaffected.
    Application.put_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.Broken)

    assert {:error, _reason} = Reports.process(report.id)

    assert %{status: "failed"} = Reports.get_care_report(report.id)
  after
    Application.put_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.Memory)
  end

  test "queue memory adapter round-trips a message" do
    drain_queue()

    patient = patient_fixture(%{"name" => "QueueRoundTrip"})
    {:ok, report} = Reports.request(patient.id)

    assert {:ok, [%{body: body, receipt_handle: handle}]} = Queue.resolve().receive_message()
    assert %{"report_id" => report.id} == Jason.decode!(body)
    assert :ok = Queue.resolve().delete_message(handle)
    assert {:ok, []} = Queue.resolve().receive_message()
  end

  defp drain_queue do
    case Queue.resolve().receive_message() do
      {:ok, []} ->
        :ok

      {:ok, messages} ->
        Enum.each(messages, fn %{receipt_handle: handle} ->
          Queue.resolve().delete_message(handle)
        end)

        drain_queue()
    end
  end

  test "request/2 returns queued status when the queue integration is disabled" do
    patient = patient_fixture(%{"name" => "DisabledQueue"})
    Application.put_env(:care_pulse, :queue_adapter, CarePulse.Reports.Queue.Disabled)

    assert {:ok, report} = Reports.request(patient.id)
    assert report.status == "queued"
  after
    Application.put_env(:care_pulse, :queue_adapter, CarePulse.Reports.Queue.Memory)
  end
end

defmodule CarePulse.Reports.Storage.Broken do
  @moduledoc false

  @behaviour CarePulse.Reports.Storage

  @impl true
  def put_object(_bucket, _key, _body), do: {:error, :storage_down}

  @impl true
  def get_object(_bucket, _key), do: {:error, :storage_down}
end

defmodule CarePulse.Reports.Queue.Disabled do
  @moduledoc false

  @behaviour CarePulse.Reports.Queue

  @impl true
  def enqueue(_report), do: {:ok, :disabled}

  @impl true
  def receive_message, do: {:ok, []}

  @impl true
  def delete_message(_receipt_handle), do: :ok
end
