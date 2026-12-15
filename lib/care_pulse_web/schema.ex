defmodule CarePulseWeb.Schema do
  @moduledoc """
  Absinthe GraphQL schema for the Care Pulse API.

  Queries expose the read models (patients, appointments by day, alerts,
  dashboard stats), mutations wrap the domain contexts (scheduling, vitals
  ingestion, report requests, alert acknowledgement) and subscriptions push
  live clinical events (`alertCreated`, `vitalsRecorded`,
  `appointmentChanged`) to the dashboard via Absinthe.Phoenix.
  """

  use Absinthe.Schema

  import_types CarePulseWeb.Schema.Types
  import_types Absinthe.Type.Custom

  query do
    field :health, :health do
      description "Liveness probe for the GraphQL API."
      resolve fn _parent, _args, _info -> {:ok, %{status: "ok"}} end
    end

    field :patient, :patient do
      description "A single patient by id."
      arg :id, non_null(:id)

      resolve &CarePulseWeb.Schema.Resolvers.Patients.get/3
    end

    field :patients, list_of(non_null(:patient)) do
      description "Patients ordered by name, paginated."
      arg :limit, :integer
      arg :offset, :integer

      resolve &CarePulseWeb.Schema.Resolvers.Patients.list/3
    end

    field :appointments_by_day, list_of(non_null(:appointment)) do
      description "Appointments scheduled on the given UTC day."
      arg :date, non_null(:date)

      resolve &CarePulseWeb.Schema.Resolvers.Appointments.by_day/3
    end

    field :alerts, list_of(non_null(:alert)) do
      description "Clinical alerts, newest first. `activeOnly` filters to unacknowledged alerts."
      arg :active_only, :boolean

      resolve &CarePulseWeb.Schema.Resolvers.Alerts.list/3
    end

    field :dashboard_stats, :dashboard_stats do
      description "Aggregates for the dashboard header cards."

      resolve &CarePulseWeb.Schema.Resolvers.Dashboard.stats/3
    end
  end

  mutation do
    field :create_patient, :patient do
      description "Registers a patient."
      arg :name, non_null(:string)
      arg :mrn, non_null(:string)
      arg :date_of_birth, :date
      arg :phone, :string
      arg :notes, :string

      resolve &CarePulseWeb.Schema.Resolvers.Patients.create/3
    end

    field :schedule_appointment, :appointment do
      description "Books an appointment for a patient and broadcasts the change."
      arg :patient_id, non_null(:id)
      arg :scheduled_at, non_null(:datetime)
      arg :reason, :string

      resolve &CarePulseWeb.Schema.Resolvers.Appointments.schedule/3
    end

    field :cancel_appointment, :appointment do
      description "Cancels an appointment by id."
      arg :id, non_null(:id)

      resolve &CarePulseWeb.Schema.Resolvers.Appointments.cancel/3
    end

    field :complete_appointment, :appointment do
      description "Marks an appointment completed by id."
      arg :id, non_null(:id)

      resolve &CarePulseWeb.Schema.Resolvers.Appointments.complete/3
    end

    field :record_vitals, :alert do
      description """
      Ingests a vitals reading through the shared pipeline. Returns the
      clinical alert raised by the threshold rules, or nil when the reading
      is within range.
      """
      arg :patient_id, non_null(:id)
      arg :recorded_at, non_null(:datetime)
      arg :heart_rate, :integer
      arg :spo2, :integer
      arg :temperature, :float

      resolve &CarePulseWeb.Schema.Resolvers.Alerts.record_vitals/3
    end

    field :acknowledge_alert, :alert do
      description "Acknowledges an alert (stamps acknowledged_at)."
      arg :id, non_null(:id)

      resolve &CarePulseWeb.Schema.Resolvers.Alerts.acknowledge/3
    end

    field :request_care_report, :care_report do
      description """
      Requests an async care summary report. With REPORTS_ENABLED the row is
      enqueued on SQS and processed by the worker; otherwise it is returned
      with status "queued" (local/demo mode).
      """
      arg :patient_id, non_null(:id)

      resolve &CarePulseWeb.Schema.Resolvers.Reports.request/3
    end
  end

  subscription do
    field :alert_created, :alert do
      description "Fires whenever a vitals reading breaches a threshold."

      arg :patient_id, :id

      config fn args, _info ->
        if args[:patient_id] do
          {:ok, topic: "alerts:patient:" <> to_string(args.patient_id)}
        else
          {:ok, topic: "alerts:lobby"}
        end
      end
    end

    field :vitals_recorded, :vitals do
      description "Fires for every ingested vitals reading."

      arg :patient_id, :id

      config fn args, _info ->
        if args[:patient_id] do
          {:ok, topic: "vitals:patient:" <> to_string(args.patient_id)}
        else
          {:ok, topic: "vitals:lobby"}
        end
      end
    end

    field :appointment_changed, :appointment do
      description "Fires on scheduling, completion and cancellation."

      arg :patient_id, :id

      config fn args, _info ->
        if args[:patient_id] do
          {:ok, topic: "appointments:patient:" <> to_string(args.patient_id)}
        else
          {:ok, topic: "appointments:lobby"}
        end
      end
    end
  end

  # ------------------------------------------------------------------
  # Context
  # ------------------------------------------------------------------

  @doc """
  Builds the Absinthe context. Absinthe.Plug copies `conn.assigns`, so the
  authenticated operator lands here automatically when auth is enabled.
  """
  @spec context(map()) :: map()
  def context(ctx), do: ctx
end
