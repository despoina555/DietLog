import SwiftUI

struct SettingsView: View {
    @AppStorage("dailyCalorieGoal") private var goal: Double = 1500
    @State private var goalText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Daily Goal")
                        Spacer()
                        TextField("kcal", text: $goalText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                            .onChange(of: goalText) { _, newValue in
                                if let value = Double(newValue), value > 0 {
                                    goal = value
                                }
                            }
                        Text("kcal")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Calorie Goal")
                } footer: {
                    Text("Your daily calorie target. Used in the progress bar and PDF summaries.")
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Data", value: "Stored on device · iCloud sync when signed in")
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                goalText = "\(Int(goal))"
            }
        }
    }
}
