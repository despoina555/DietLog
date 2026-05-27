import SwiftUI

struct DailyCalorieSummaryView: View {
    let total: Double
    let goal: Double

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(total / goal, 1.0)
    }

    private var isOverGoal: Bool { total > goal }

    private var progressColor: Color {
        isOverGoal ? .red : .accentColor
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(total))")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(isOverGoal ? .red : .primary)
                Text("/ \(Int(goal)) kcal")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                if isOverGoal {
                    Label("+\(Int(total - goal))", systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                } else {
                    Text("\(Int(goal - total)) remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: progress)
                .tint(progressColor)
                .scaleEffect(x: 1, y: 2, anchor: .center)
        }
        .padding(.vertical, 4)
    }
}
