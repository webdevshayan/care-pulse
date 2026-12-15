defmodule CarePulse.Reports.Storage.S3 do
  @moduledoc """
  S3 implementation of `CarePulse.Reports.Storage` (via ExAws). The bucket
  comes from the `s3_bucket` key of the `:care_pulse` application environment
  (set from `S3_BUCKET` in config/runtime.exs). Reports are stored as JSON
  documents under the `reports/` prefix.
  """

  @behaviour CarePulse.Reports.Storage

  @impl true
  def put_object(bucket, key, body) do
    case ExAws.request(ExAws.S3.put_object(bucket, key, body)) do
      {:ok, _response} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def get_object(bucket, key) do
    case ExAws.request(ExAws.S3.get_object(bucket, key)) do
      {:ok, %{body: body}} -> {:ok, body}
      {:error, reason} -> {:error, reason}
    end
  end
end
