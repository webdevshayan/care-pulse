defmodule CarePulse.Vitals.Rules do
  @moduledoc """
  Pure threshold engine for vitals readings.

  `evaluate/1` inspects a vitals map (a `CarePulse.Vitals.Vital` struct or any
  map with `:heart_rate` / `:spo2` keys) and returns either `nil` or an
  `%CarePulse.Vitals.Rules.Alert{}`:

    * `heart_rate > 130` or `heart_rate < 45`  → `:high`
    * `spo2 < 92`                              → `:high`
    * `spo2 < 85`                              → `:critical`

  Boundary behaviour: 130 bpm and 92% SpO2 do **not** alert; 131 bpm, 44 bpm,
  91% SpO2 and 84% SpO2 do. Missing (nil) values never alert.
  """

  defmodule Alert do
    @moduledoc false
    defstruct [:severity, :message]

    @type t :: %__MODULE__{severity: :high | :critical, message: String.t()}
  end

  @critical_spo2 85
  @high_spo2 92
  @tachycardia 130
  @bradycardia 45

  @spec evaluate(%{optional(:heart_rate) => integer() | nil, optional(:spo2) => integer() | nil}) ::
          Alert.t() | nil
  def evaluate(vitals)

  def evaluate(%{spo2: spo2}) when is_integer(spo2) and spo2 < @critical_spo2 do
    %Alert{severity: :critical, message: "SpO2 critically low at #{spo2}% — immediate response required"}
  end

  def evaluate(%{spo2: spo2}) when is_integer(spo2) and spo2 < @high_spo2 do
    %Alert{severity: :high, message: "SpO2 low at #{spo2}%"}
  end

  def evaluate(%{heart_rate: heart_rate})
      when is_integer(heart_rate) and heart_rate > @tachycardia do
    %Alert{severity: :high, message: "Heart rate high at #{heart_rate} bpm"}
  end

  def evaluate(%{heart_rate: heart_rate})
      when is_integer(heart_rate) and heart_rate < @bradycardia do
    %Alert{severity: :high, message: "Heart rate low at #{heart_rate} bpm"}
  end

  def evaluate(_vitals), do: nil
end
