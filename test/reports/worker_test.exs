defmodule CarePulse.Reports.WorkerTest do
  use CarePulse.DataCase, async: true

  alias CarePulse.Reports
  alias CarePulse.Reports.Queue
  alias CarePulse.Reports.Storage

  setup do
    # Memory queue/storage adapters are configured in config/test.exs; make
    # sure the GenServers exist even when the supervisor skipped them.
    {:ok, _} = start_supervised(Queue.Memory)
    {:ok, _} = start_supervised(Storage.Memory)

    Application.put_env(:care_pulse, :s3_bucket, "care-pulse-test")

    on_exit(fn -> Application.delete_env(:care_pulse, :s3_bucket) end)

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

    # No object store reachable: point the adapter at a broken module.
    Application.put_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.Broken)

    assert {:error, _reason} = Reports.process(report.id)

    assert %{status: "failed"} = Reports.get_care_report(report.id)
  end

  test "queue memory adapter round-trips a message" do
    patient = patient_fixture(%{"name" => "QueueRoundTrip"})
    {:ok, report} = Reports.request(patient.id)

    assert {:ok, [%{body: body, receipt_handle: handle}]} = Queue.resolve().receive_message()
    assert %{"report_id" => report.id} == Jason.decode!(body)
    assert :ok = Queue.resolve().delete_message(handle)
    assert {:ok, []} = Queue.resolve().receive_message()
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
