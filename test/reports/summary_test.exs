defmodule CarePulse.Reports.SummaryTest do
  use ExUnit.Case, async: true

  alias CarePulse.Reports

  @now ~U[2026-03-01T12:00:00Z]

  describe "build_summary/2" do
    test "totals and completed counts" do
      input = %{
        patient: %{name: "Daniel Reyes"},
        appointments: [
          %{status: "completed", scheduled_at: @now},
          %{status: "completed", scheduled_at: @now},
          %{status: "scheduled", scheduled_at: @now},
          %{status: "cancelled", scheduled_at: @now}
        ],
        vitals: []
      }

      summary = Reports.build_summary(input, @now)

      assert summary.patient_name == "Daniel Reyes"
      assert summary.total_appointments == 4
      assert summary.completed_appointments == 2
      assert is_nil(summary.avg_heart_rate)
      assert is_nil(summary.min_spo2)
      assert summary.generated_at == @now
    end

    test "average heart rate and min spo2 over numeric readings" do
      input = %{
        patient: %{name: "Amara"},
        appointments: [],
        vitals: [
          %{heart_rate: 70, spo2: 98, recorded_at: @now},
          %{heart_rate: 90, spo2: 94, recorded_at: @now},
          %{heart_rate: nil, spo2: nil, recorded_at: @now}
        ]
      }

      summary = Reports.build_summary(input, @now)

      assert summary.avg_heart_rate == 80.0
      assert summary.min_spo2 == 94
    end

    test "empty inputs produce nils and zeros" do
      summary = Reports.build_summary(%{patient: %{}, appointments: [], vitals: []}, @now)

      assert summary.total_appointments == 0
      assert is_nil(summary.avg_heart_rate)
      assert is_nil(summary.min_spo2)
      assert is_nil(summary.patient_name)
    end

    test "accepts string-keyed maps too" do
      input = %{
        "patient" => %{"name" => "George"},
        "appointments" => [%{"status" => "completed"}],
        "vitals" => [%{"heart_rate" => 66, "spo2" => 99}]
      }

      summary = Reports.build_summary(input, @now)

      assert summary.patient_name == "George"
      assert summary.completed_appointments == 1
      assert summary.avg_heart_rate == 66.0
      assert summary.min_spo2 == 99
    end
  end
end
