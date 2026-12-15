import Config

# Development environment. The database URL, Kafka/SQS/S3 toggles and the
# endpoint host/port can still be overridden per boot from config/runtime.exs.

config :care_pulse, CarePulseWeb.Endpoint,
  debug_errors: true,
  code_reloader: true,
  check_origin: false,
  server: true

# GraphiQL sandbox at /api/graphiql (guarded by this flag in the router).
config :care_pulse, dev_routes: true

config :logger, level: :debug
