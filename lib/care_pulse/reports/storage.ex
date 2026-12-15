defmodule CarePulse.Reports.Storage do
  @moduledoc """
  Behaviour for report object storage.

  The default adapter is `CarePulse.Reports.Storage.S3` (AWS S3 via ExAws);
  `CarePulse.Reports.Storage.Memory` keeps objects in a GenServer for tests
  and local development. The adapter is selected with the `:storage_adapter`
  key of the `:care_pulse` application environment.
  """

  @doc "Uploads `body` to `bucket` under `key`. Returns `:ok` or `{:error, term()}`."
  @callback put_object(bucket :: String.t() | nil, key :: String.t(), body :: binary()) ::
              :ok | {:error, term()}

  @doc "Reads `key` back from `bucket`."
  @callback get_object(bucket :: String.t() | nil, key :: String.t()) ::
              {:ok, binary()} | {:error, term()}

  @doc "Returns the configured storage adapter module."
  @spec resolve() :: module()
  def resolve do
    Application.get_env(:care_pulse, :storage_adapter, CarePulse.Reports.Storage.S3)
  end
end
