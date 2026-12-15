import Config

# Runtime configuration — evaluated once per boot (mix phx.server, mix run,
# mix test, ...) so every deployment knob comes from the environment.
#
# Knobs (all optional):
#   DATABASE_URL       Postgres connection URL
#   SECRET_KEY_BASE    endpoint secret (falls back to the long dev default)
#   PHX_HOST / PHX_PORT / PHX_CHECK_ORIGIN
#   AUTH_REQUIRED      "true"/"false" bearer-token enforcement on /api
#   DEMO_MODE          "true" disables auth for local/demo deployments
#   KAFKA_ENABLED / KAFKA_BROKERS
#   REPORTS_ENABLED / SQS_QUEUE_URL / SQS_REGION / SQS_ENDPOINT_URL
#   S3_BUCKET / S3_ENDPOINT_URL

defmodule CarePulse.RuntimeConfig do
  @moduledoc false

  def parse_bool(nil, default), do: default
  def parse_bool("true", _default), do: true
  def parse_bool("1", _default), do: true
  def parse_bool("false", _default), do: false
  def parse_bool("0", _default), do: false
  def parse_bool(_other, default), do: default

  def parse_port(nil, default), do: default
  def parse_port(port, _default) do
    case Integer.parse(port) do
      {int, ""} when int > 0 -> int
      _ -> default
    end
  end

  # LocalStack-style endpoint override: ["http://localhost:4566"] is translated
  # into the scheme/host/port config ExAws uses for a specific service.
  def aws_endpoint_config(nil, _default_scheme), do: []

  def aws_endpoint_config(url, default_scheme) do
    case URI.parse(url) do
      %URI{scheme: scheme, host: host} when is_binary(host) and host != "" ->
        [
          scheme: scheme || default_scheme,
          host: host,
          port: port(url, scheme)
        ]

      _ ->
        []
    end
  end

  defp port(url, scheme) do
    uri = URI.parse(url)
    uri.port || (if scheme == "https", do: 443, else: 80)
  end
end

# ---------------------------------------------------------------------
# Web endpoint
# ---------------------------------------------------------------------

config :care_pulse, CarePulseWeb.Endpoint,
  url: [host: System.get_env("PHX_HOST", "localhost")],
  secret_key_base:
    System.get_env("SECRET_KEY_BASE") ||
      "care-pulse-dev-secret-key-base-0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

config :care_pulse, CarePulseWeb.Endpoint,
  http: [
    ip: {0, 0, 0, 0},
    port: CarePulse.RuntimeConfig.parse_port(System.get_env("PHX_PORT"), 4000)
  ]

# check_origin: false allows any origin (local dev/demo); a comma-separated
# PHX_CHECK_ORIGIN list restricts the websocket + CORS origins in production.
case System.get_env("PHX_CHECK_ORIGIN") do
  nil -> :ok
  "" -> :ok
  origins -> config :care_pulse, CarePulseWeb.Endpoint, check_origin: String.split(origins, ",")
end

# ---------------------------------------------------------------------
# Bearer-token auth on /api
# ---------------------------------------------------------------------

demo_mode = CarePulse.RuntimeConfig.parse_bool(System.get_env("DEMO_MODE"), false)

config :care_pulse,
  auth_required:
    CarePulse.RuntimeConfig.parse_bool(
      System.get_env("AUTH_REQUIRED"),
      if(demo_mode, do: false, else: config_env() == :prod)
    )

# ---------------------------------------------------------------------
# Database
# ---------------------------------------------------------------------

if config_env() == :test do
  # The test database is fully determined in config/test.exs.
  :ok
else
  default_db =
    if config_env() == :prod do
      "ecto://postgres:postgres@localhost:5432/care_pulse"
    else
      "ecto://postgres:postgres@localhost:5432/care_pulse_dev"
    end

  config :care_pulse, CarePulse.Repo,
    url: System.get_env("DATABASE_URL") || default_db,
    pool_size:
      CarePulse.RuntimeConfig.parse_port(System.get_env("POOL_SIZE"), 10)
end

# ---------------------------------------------------------------------
# Kafka (vitals ingestion)
# ---------------------------------------------------------------------

config :care_pulse,
  kafka_enabled: CarePulse.RuntimeConfig.parse_bool(System.get_env("KAFKA_ENABLED"), false),
  kafka_brokers: System.get_env("KAFKA_BROKERS", "localhost:9092")

# ---------------------------------------------------------------------
# Care reports (SQS + S3)
# ---------------------------------------------------------------------

config :care_pulse,
  reports_enabled: CarePulse.RuntimeConfig.parse_bool(System.get_env("REPORTS_ENABLED"), false),
  sqs_queue_url: System.get_env("SQS_QUEUE_URL"),
  sqs_region: System.get_env("SQS_REGION", "us-east-1"),
  s3_bucket: System.get_env("S3_BUCKET")

sqs_endpoint = CarePulse.RuntimeConfig.aws_endpoint_config(System.get_env("SQS_ENDPOINT_URL"), "http")

unless Enum.empty?(sqs_endpoint) do
  config :ex_aws, :sqs, sqs_endpoint
end

s3_endpoint = CarePulse.RuntimeConfig.aws_endpoint_config(System.get_env("S3_ENDPOINT_URL"), "http")

unless Enum.empty?(s3_endpoint) do
  config :ex_aws, :s3, s3_endpoint
end

region = System.get_env("SQS_REGION", "us-east-1")
config :ex_aws, region: region
