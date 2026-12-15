import Config

# Test environment. No Kafka, SQS or S3: the report pipeline uses the memory
# queue/storage adapters and Kafka stays disabled (see config/config.exs).

config :care_pulse, CarePulse.Repo,
  # CI provides DATABASE_URL (e.g. ecto://postgres:postgres@localhost:5432/care_pulse_test).
  url: System.get_env("DATABASE_URL") || "ecto://postgres:postgres@localhost:5432/care_pulse_test",
  pool: Ecto.Adapters.SQL.Sandbox

config :care_pulse, CarePulseWeb.Endpoint,
  server: false

# Report pipeline uses the in-memory adapters so the worker/queue tests run
# without any AWS infrastructure.
config :care_pulse,
  queue_adapter: CarePulse.Reports.Queue.Memory,
  storage_adapter: CarePulse.Reports.Storage.Memory

config :logger, level: :warning
