defmodule CarePulse.Vitals.RulesTest do
  use ExUnit.Case, async: true

  alias CarePulse.Vitals.Rules

  describe "evaluate/1 — heart rate" do
    test "130 bpm does not alert (boundary)" do
      assert Rules.evaluate(%{heart_rate: 130, spo2: nil}) == nil
    end

    test "131 bpm alerts high" do
      alert = Rules.evaluate(%{heart_rate: 131, spo2: nil})
      assert alert.severity == :high
      assert alert.message =~ "131"
    end

    test "45 bpm does not alert (boundary)" do
      assert Rules.evaluate(%{heart_rate: 45, spo2: nil}) == nil
    end

    test "44 bpm alerts high" do
      alert = Rules.evaluate(%{heart_rate: 44, spo2: nil})
      assert alert.severity == :high
    end

    test "72 bpm does not alert" do
      assert Rules.evaluate(%{heart_rate: 72, spo2: nil}) == nil
    end
  end

  describe "evaluate/1 — SpO2" do
    test "92% does not alert (boundary)" do
      assert Rules.evaluate(%{heart_rate: nil, spo2: 92}) == nil
    end

    test "91% alerts high" do
      alert = Rules.evaluate(%{heart_rate: nil, spo2: 91})
      assert alert.severity == :high
    end

    test "85% alerts high, not critical (boundary)" do
      alert = Rules.evaluate(%{heart_rate: nil, spo2: 85})
      assert alert.severity == :high
    end

    test "84% alerts critical" do
      alert = Rules.evaluate(%{heart_rate: nil, spo2: 84})
      assert alert.severity == :critical
    end
  end

  describe "evaluate/1 — combined readings and missing data" do
    test "both breaches report the most severe (spo2 critical wins)" do
      alert = Rules.evaluate(%{heart_rate: 150, spo2: 80})
      assert alert.severity == :critical
    end

    test "nil metrics never alert" do
      assert Rules.evaluate(%{heart_rate: nil, spo2: nil}) == nil
      assert Rules.evaluate(%{}) == nil
    end

    test "string values never alert (types are validated upstream)" do
      assert Rules.evaluate(%{heart_rate: "143", spo2: "97"}) == nil
    end
  end
end
