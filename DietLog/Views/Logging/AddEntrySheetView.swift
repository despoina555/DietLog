import SwiftUI
import SwiftData

struct AddEntrySheetView: View {
    let slot: MealSlot
    let onSave: (String, Double, EntryKind) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \MealTemplate.name) private var allTemplates: [MealTemplate]

    @State private var searchText = ""
    @State private var showFreeform = false
    @State private var freeformName = ""
    @State private var freeformCalories = ""

    private var favourites: [MealTemplate] {
        allTemplates.filter { $0.isFavourite }
    }

    private var filteredTemplates: [MealTemplate] {
        guard !searchText.isEmpty else { return allTemplates }
        return allTemplates.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            if showFreeform {
                freeformForm
            } else {
                templatePicker
            }
        }
    }

    // MARK: - Template picker

    private var templatePicker: some View {
        List {
            if !showFreeform {
                Section {
                    Button {
                        showFreeform = true
                    } label: {
                        Label("Enter manually", systemImage: "pencil.circle.fill")
                    }
                }
            }

            if searchText.isEmpty && !favourites.isEmpty {
                Section("Favourites") {
                    ForEach(favourites) { template in
                        templateRow(template)
                    }
                }
            }

            Section("All Templates") {
                ForEach(filteredTemplates) { template in
                    templateRow(template)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search templates")
        .navigationTitle("Add to \(slot.displayName)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    private func templateRow(_ template: MealTemplate) -> some View {
        Button {
            onSave(template.name, template.totalCalories, .template)
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(template.name)
                        .foregroundStyle(.primary)
                    Text("\(Int(template.totalCalories)) kcal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if template.isFavourite {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                        .font(.caption)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Freeform entry

    private var freeformForm: some View {
        Form {
            Section("Meal / Food Name") {
                TextField("e.g. Restaurant pasta", text: $freeformName)
            }
            Section("Estimated Calories") {
                TextField("kcal", text: $freeformCalories)
                    .keyboardType(.numberPad)
            }
        }
        .navigationTitle("Manual Entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Back") { showFreeform = false }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") {
                    let name = freeformName.trimmingCharacters(in: .whitespaces)
                    let cal = Double(freeformCalories) ?? 0
                    guard !name.isEmpty else { return }
                    onSave(name, cal, .freeform)
                    dismiss()
                }
                .disabled(freeformName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }
}
