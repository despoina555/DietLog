import SwiftUI
import SwiftData

struct ActivityLoggingView: View {
    let onSave: (_ name: String, _ caloriesPerHour: Double, _ minutes: Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(ActivityCatalog.self) private var catalog

    @State private var searchText = ""
    @State private var selectedActivity: Activity? = nil
    @State private var minutesText = ""

    @State private var showCustom = false
    @State private var customName = ""
    @State private var customCaloriesPerHourText = ""

    var body: some View {
        NavigationStack {
            if showCustom {
                customForm
            } else if let activity = selectedActivity {
                minutesForm(for: activity.name, caloriesPerHour: activity.caloriesPerHour)
            } else {
                catalogPicker
            }
        }
    }

    // MARK: - Catalog picker

    private var filteredActivities: [Activity] {
        catalog.search(searchText)
    }

    private var groupedActivities: [(category: String, items: [Activity])] {
        let groups = Dictionary(grouping: filteredActivities) { $0.category ?? "Other" }
        return groups
            .map { (category: $0.key, items: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.category < $1.category }
    }

    private var catalogPicker: some View {
        List {
            Section {
                Button {
                    showCustom = true
                } label: {
                    Label("Custom activity", systemImage: "pencil.circle.fill")
                }
            }

            ForEach(groupedActivities, id: \.category) { group in
                Section(group.category) {
                    ForEach(group.items) { activity in
                        Button {
                            selectedActivity = activity
                        } label: {
                            HStack {
                                Text(activity.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(Int(activity.caloriesPerHour)) kcal/h")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search activities")
        .navigationTitle("Log Activity")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    // MARK: - Minutes form (after picking a seeded activity)

    private var parsedMinutes: Int { Int(minutesText) ?? 0 }

    private func minutesForm(for name: String, caloriesPerHour: Double) -> some View {
        Form {
            Section("Activity") {
                HStack {
                    Text(name)
                    Spacer()
                    Text("\(Int(caloriesPerHour)) kcal/h")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }
            }
            Section("Duration") {
                TextField("Minutes", text: $minutesText)
                    .keyboardType(.numberPad)
            }
            if parsedMinutes > 0 {
                Section("Estimated burn") {
                    Text("\(Int(caloriesPerHour * Double(parsedMinutes) / 60.0)) kcal")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Duration")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Back") { selectedActivity = nil }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    onSave(name, caloriesPerHour, parsedMinutes)
                    dismiss()
                }
                .disabled(parsedMinutes <= 0)
            }
        }
    }

    // MARK: - Custom activity form

    private var parsedCustomCaloriesPerHour: Double {
        Double(customCaloriesPerHourText) ?? 0
    }

    private var customNameTrimmed: String {
        customName.trimmingCharacters(in: .whitespaces)
    }

    private var customFormIsValid: Bool {
        !customNameTrimmed.isEmpty &&
        parsedCustomCaloriesPerHour > 0 &&
        parsedMinutes > 0
    }

    private var customForm: some View {
        Form {
            Section("Activity name") {
                TextField("e.g. Trampoline", text: $customName)
            }
            Section("Calories per hour") {
                TextField("kcal/h", text: $customCaloriesPerHourText)
                    .keyboardType(.numberPad)
            }
            Section("Duration") {
                TextField("Minutes", text: $minutesText)
                    .keyboardType(.numberPad)
            }
            if customFormIsValid {
                Section("Estimated burn") {
                    Text("\(Int(parsedCustomCaloriesPerHour * Double(parsedMinutes) / 60.0)) kcal")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Custom Activity")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Back") { showCustom = false }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    onSave(customNameTrimmed, parsedCustomCaloriesPerHour, parsedMinutes)
                    dismiss()
                }
                .disabled(!customFormIsValid)
            }
        }
    }
}
