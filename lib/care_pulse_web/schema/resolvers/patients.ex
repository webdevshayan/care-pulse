defmodule CarePulseWeb.Schema.Resolvers.Patients do
  @moduledoc """
  Patient resolvers. Changeset failures are translated into structured
  GraphQL errors (`field` + `message` details) so clients can render form
  errors without parsing text.
  """

  alias CarePulse.Patients

  def get(_parent, %{id: id}, _info) do
    case Patients.get_patient(id) do
      nil -> {:error, %{message: "Patient not found.", code: :not_found}}
      patient -> {:ok, patient}
    end
  end

  def list(_parent, args, _info) do
    {:ok, Patients.list_patients(limit: args[:limit] || 50, offset: args[:offset] || 0)}
  end

  def create(_parent, args, _info) do
    case Patients.create_patient(args) do
      {:ok, patient} -> {:ok, patient}
      {:error, changeset} -> {:error, changeset_errors(changeset)}
    end
  end

  @doc """
  Translates a changeset into an Absinthe-friendly error map:

      %{
        message: "The request was rejected: mrn has already been taken.",
        details: [%{field: "mrn", message: "has already been taken"}]
      }
  """
  def changeset_errors(changeset) do
    details =
      Ecto.Changeset.traverse_errors(changeset, fn
        {msg, opts} ->
          Enum.reduce(opts, msg, fn {key, value}, acc ->
            String.replace(acc, "%{#{key}}", to_string(value))
          end)

        msg ->
          msg
      end)

    details_list =
      for {field, messages} <- details,
          message <- List.wrap(messages) do
        %{field: to_string(field), message: message}
      end

    summary =
      details_list
      |> Enum.map(&"#{&1.field} #{&1.message}")
      |> Enum.join("; ")

    %{
      message: if(summary == "", do: "The request was invalid.", else: "The request was rejected: " <> summary <> "."),
      details: details_list,
      code: :invalid_input
    }
  end
end
