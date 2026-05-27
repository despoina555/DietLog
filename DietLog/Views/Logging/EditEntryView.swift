import SwiftUI
import SwiftData

struct EditEntryView: View {
    @Bindable var entry: MealEntry
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \MealTemplate.name) private var templates: [MealTemplate]

    @State private var freeformName = ""
    @State private var freeformCalories = ""
    @State private var showTemplatePicker = false

    var body: some View {
        NavigationStack {
            Form {
                if entry.kind == .freeform {
                    Section("Name") {
                        TextField("Name", text: $freeformName)
                    }
                    Section("Calories") {
                        TextField("kcal", text: $freeformCalories)
                            .keyboardType(.numberPad)
                    }
                } else {
                    Section("Template Entry") {
                        LabeledContent("Meal", value: entry.displayName)
                        LabeledContent("Calories", value: "\(Int(entry.caloriesSnapshot)) kcal")
                    }
                    Section {
                        Button("Change Template") {
                            showTemplatePicker = true
                        }
                    }
                }
            }
            .navigationTitle("Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear {
                freeformName = entry.displayName
                freeformCalories = "\(Int(entry.caloriesSnapshot))"
            }
            .sheet(isPresented: $showTemplatePicker) {
                NavigationStack {
                    List(templates) { template in
                        Button {
                            entry.displayName = template.name
                            entry.caloriesSnapshot = template.totalCalories
                            showTemplatePicker = false
                        } label: {
                            TemplateRowView(template: template)
                        }
                        .foregroundStyle(.primary)
                    }
                    .navigationTitle("Choose Template")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showTemplatePicker = false }
                        }
                    }
                }
            }
        }
    }

    private func save() {
        if entry.kind == .freeform {
            let trimmed = freeformName.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return }
            entry.displayName = trimmed
            entry.caloriesSnapshot = Double(freeformCalories) ?? entry.caloriesSnapshot
        }
        dismiss()
    }
}
