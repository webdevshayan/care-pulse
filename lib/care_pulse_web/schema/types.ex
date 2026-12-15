defmodule CarePulseWeb.Schema.Types do
  @moduledoc """
  GraphQL object types. The object-level resolvers derive associated entities
  from foreign keys (e.g. `patient` on an alert) with targeted lookups so
  every selection set works without N+1 eager-loading machinery.
  """

  use Absinthe.Schema.Notation

  alias CarePulse.Patients

  scalar :json, name: "JSON" do
    description "Arbitrary JSON value (report payloads)."

    serialize fn value -> value end

    parse fn value -> value end
  end

  object :health do
    field :status, non_null(:string)
  end

  object :patient do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :mrn, non_null(:string)
    field :date_of_birth, :date
    field :phone, :string
    field :notes, :string
    field :inserted_at, non_null(:datetime)

    field :appointments, list_of(non_null(:appointment)) do
      description "Most recent appointments for the patient, newest first."

      resolve fn patient, _args, _info ->
        {:ok, CarePulse.Appointments.list_for_patient(patient.id, limit: 50)}
      end
    end

    field :alerts, list_of(non_null(:alert)) do
      description "Most recent alerts for the patient."

      resolve fn patient, _args, _info ->
        {:ok, CarePulse.Alerts.list_alerts(CarePulse.Alerts.recent(200)) |> Enum.filter(&(&1.patient_id == patient.id)) |> Enum.take(50)}
      end
    end

    field :vitals, list_of(non_null(:vitals)) do
      description "Most recent vitals readings for the patient."

      resolve fn patient, _args, _info ->
        {:ok, CarePulse.Vitals.recent_for_patient(patient.id, 50)}
      end
    end
  end

  object :appointment do
    field :id, non_null(:id)
    field :scheduled_at, non_null(:datetime)
    field :status, non_null(:string)
    field :reason, :string
    field :inserted_at, non_null(:datetime)

    field :patient, :patient do
      resolve fn appointment, _args, _info ->
        {:ok, Patients.get_patient(appointment.patient_id)}
      end
    end
  end

  object :vitals do
    field :id, non_null(:id)
    field :recorded_at, non_null(:datetime)
    field :heart_rate, :integer
    field :spo2, :integer
    field :temperature, :float
    field :inserted_at, non_null(:datetime)

    field :patient, :patient do
      resolve fn vitals, _args, _info ->
        {:ok, Patients.get_patient(vitals.patient_id)}
      end
    end
  end

  object :alert do
    field :id, non_null(:id)
    field :severity, non_null(:string)
    field :message, non_null(:string)
    field :acknowledged_at, :datetime
    field :inserted_at, non_null(:datetime)

    field :patient, :patient do
      resolve fn alert, _args, _info ->
        {:ok, Patients.get_patient(alert.patient_id)}
      end
    end
  end

  object :care_report do
    field :id, non_null(:id)
    field :status, non_null(:string)
    field :payload, :json
    field :inserted_at, non_null(:datetime)

    field :patient, :patient do
      resolve fn report, _args, _info ->
        {:ok, Patients.get_patient(report.patient_id)}
      end
    end
  end

  object :dashboard_stats do
    field :patients_count, non_null(:integer)
    field :appointments_today, non_null(:integer)
    field :active_alerts, non_null(:integer)
    field :reports_ready, non_null(:integer)
  end
end
