import SwiftUI
import Charts

struct CalorieChartView: View {
    let data: [DayCalorieData]
    let goal: Double

    var body: some View {
        Chart {
            ForEach(data) { item in
                BarMark(
                    x: .value("Date", item.label),
                    y: .value("Calories", item.calories)
                )
                .foregroundStyle(item.calories > goal ? Color.red.opacity(0.8) : Color.accentColor.opacity(0.8))
                .cornerRadius(4)
            }

            RuleMark(y: .value("Goal", goal))
                .foregroundStyle(.orange)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                .annotation(position: .trailing, alignment: .leading) {
                    Text("Goal")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let label = value.as(String.self) {
                        Text(label)
                            .font(.system(size: 9))
                            .rotationEffect(.degrees(-45))
                    }
                }
            }
        }
    }
}

struct DayCalorieData: Identifiable {
    let id = UUID()
    let date: Date
    let label: String
    let calories: Double
}
