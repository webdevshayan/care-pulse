defmodule CarePulse.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      app: :care_pulse,
      version: @version,
      elixir: "~> 1.14",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps()
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {CarePulse.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies project dependencies.
  #
  # Kafka (brod), AWS SQS/S3 (ExAws) and GraphQL (Absinthe) are first-class
  # dependencies: the integrations are real code, gated at runtime by
  # KAFKA_ENABLED / REPORTS_ENABLED so tests never need live infrastructure.
  defp deps do
    [
      # Web framework (Bandit: pure-Elixir HTTP/WebSocket server, no ranch/cowboy)
      {:phoenix, "~> 1.7.11"},
      {:bandit, "~> 1.5"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},

      # Persistence
      {:ecto_sql, "~> 3.11"},
      {:postgrex, ">= 0.19.0"},
      {:phoenix_ecto, "~> 4.6"},

      # GraphQL (Absinthe)
      {:absinthe, "~> 1.7.6"},
      {:absinthe_plug, "~> 1.5.8"},
      {:absinthe_phoenix, "~> 2.1"},

      # Event-driven integrations
      {:brod, "~> 3.16"},
      {:ex_aws, "~> 2.5"},
      {:ex_aws_s3, "~> 2.5"},
      {:ex_aws_sqs, "~> 3.5"},
      {:hackney, "~> 1.20"},

      # Misc
      {:jason, "~> 1.4"},
      {:cors_plug, "~> 3.0"}
    ]
  end

  # Aliases are shortcuts for tasks specific to this project.
  defp aliases do
    [
      setup: ["deps.get", "ecto.setup"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"]
    ]
  end
end
