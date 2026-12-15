defmodule CarePulseWeb.ErrorJSON do
  @moduledoc """
  JSON error view used by the endpoint's `render_errors` config. Phoenix
  invokes it for framework-level errors (404/500 raised outside GraphQL).
  """

  def render(template, _assigns) do
    case template do
      "404.json" -> %{errors: %{detail: "Not found"}}
      "500.json" -> %{errors: %{detail: "Internal server error"}}
      template -> %{errors: %{detail: String.trim_trailing(template, ".json")}}
    end
  end
end
