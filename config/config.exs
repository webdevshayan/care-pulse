import Config

# Care Pulse — base (compile-time) configuration shared by every environment.
#
# Environment-specific overrides live in config/dev.exs, config/test.exs and
# config/prod.exs (imported below). Values that must be resolved at boot time
# from environment variables live in config/runtime.exs, which Mix evaluates
# automatically when the application starts.

config :care_pulse,
  ecto_repos: [CarePulse.Repo],
  # Kafka vitals ingestion (disabled by default so tests never need Kafka).
  kafka_enabled: false,
  kafka_brokers: "localhost:9092",
  kafka_topics: ["vitals.raw"],
  kafka_group_id: "care_pulse_vitals_consumer",
  kafka_begin_offset: :earliest,
  # Topic the API publishes normalized vitals events to.
  kafka_publisher_topic: "vitals.ingested",
  # Async care reports (disabled by default so tests never need SQS/S3).
  reports_enabled: false,
  reports_poll_interval_ms: 5_000,
  queue_adapter: CarePulse.Reports.Queue.SQS,
  storage_adapter: CarePulse.Reports.Storage.S3,
  s3_bucket: nil,
  # Bearer-token auth on the /api scope. Dev/test default to false so the
  # dashboard and GraphiQL can be evaluated locally; production enables it
  # from config/runtime.exs (AUTH_REQUIRED / DEMO_MODE).
  auth_required: false,
  # GraphiQL sandbox route (enabled only in dev.exs).
  dev_routes: false

config :care_pulse, CarePulse.Repo,
  url: "ecto://postgres:postgres@localhost:5432/care_pulse_dev",
  pool_size: 10

config :care_pulse, CarePulseWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  url: [host: "localhost"],
  http: [ip: {0, 0, 0, 0}, port: 4000],
  # Long fallback for local development only. Production overrides this from
  # the SECRET_KEY_BASE environment variable (see config/runtime.exs).
  secret_key_base:
    "care-pulse-dev-secret-key-base-0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  render_errors: [formats: [json: CarePulseWeb.ErrorJSON], layout: false],
  pubsub_server: CarePulse.PubSub

config :phoenix, :json_library, Jason

config :logger, level: :info

import_config "#{config_env()}.exs"
