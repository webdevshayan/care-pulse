import Config

# Production compile-time defaults. Everything that depends on the deployment
# environment (database URL, secret key base, HTTP interface, Kafka/SQS/S3
# toggles) is resolved at boot time in config/runtime.exs.

config :care_pulse, dev_routes: false

config :logger, level: :info
