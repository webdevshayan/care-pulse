defmodule CarePulse.Alerts do
  @moduledoc """
  Clinical alert context: creation (used by the vitals pipeline), listing and
  acknowledgement.
  """

  import Ecto.Query

  alias CarePulse.Alerts.Alert
  alias CarePulse.Repo

  @doc "Creates an alert. Returns `{:ok, alert}` | `{:error, changeset}`."
  def create(attrs) do
    %Alert{}
    |> Alert.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Returns a patient-facing alert by id, or nil."
  def get_alert(id), do: Repo.get(Alert, id)

  @doc "Query for alerts that have not been acknowledged yet (newest first)."
  def active do
    from(a in Alert,
      where: is_nil(a.acknowledged_at),
      order_by: [desc: a.inserted_at, desc: a.id]
    )
  end

  @doc "Query for the most recent alerts (acknowledged or not)."
  def recent(limit \\ 50) do
    from(a in Alert,
      order_by: [desc: a.inserted_at, desc: a.id],
      limit: ^limit
    )
  end

  @doc """
  Acknowledges an alert by stamping `acknowledged_at` with the current UTC
  time. Returns `{:ok, alert}` | `{:error, :not_found}` | `{:error, changeset}`.
  """
  def acknowledge(id) do
    case Repo.get(Alert, id) do
      nil ->
        {:error, :not_found}

      alert ->
        alert
        |> Alert.changeset(%{"acknowledged_at" => DateTime.utc_now() |> DateTime.truncate(:second)})
        |> Repo.update()
    end
  end

  @doc "Count of alerts not yet acknowledged."
  def count_active do
    active() |> Repo.aggregate(:count, :id)
  end

  @doc "Lists alerts per the given query function (`active/0` or `recent/1`)."
  def list_alerts(query, opts \\ []) do
    limit = Keyword.get(opts, :limit, 50)

    query
    |> limit(^limit)
    |> Repo.all()
  end
end
