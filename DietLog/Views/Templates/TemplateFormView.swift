import SwiftUI
import SwiftData

struct TemplateFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \MealTemplate.name) private var allTemplates: [MealTemplate]

    var template: MealTemplate? = nil

    @State private var name = ""
    @State private var components: [DraftComponent] = []
    @State private var showComponentPicker = false
    @State private var nameError = ""

    private var isEditing: Bool { template != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Pasta Napoli", text: $name)
                    if !nameError.isEmpty {
                        Text(nameError).foregroundStyle(.red).font(.caption)
                    }
                }

                Section {
                    ForEach(components.indices, id: \.self) { idx in
                        DraftComponentRow(component: $components[idx])
                    }
                    .onDelete { components.remove(atOffsets: $0) }

                    Button {
                        showComponentPicker = true
                    } label: {
                        Label("Add Ingredient", systemImage: "plus.circle.fill")
                    }
                } header: {
                    HStack {
                        Text("Ingredients")
                        Spacer()
                        Text("\(Int(totalCalories)) kcal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Template" : "New Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .sheet(isPresented: $showComponentPicker) {
                ComponentPickerView { ingredient, quantity, unit in
                    components.append(DraftComponent(ingredient: ingredient, quantity: quantity, unit: unit))
                }
            }
            .onAppear { populateFromExisting() }
        }
    }

    private var totalCalories: Double {
        components.reduce(0) { $0 + ($1.ingredient?.calories(quantity: $1.quantity, unit: $1.unit) ?? 0) }
    }

    private func populateFromExisting() {
        guard let template else { return }
        name = template.name
        components = template.sortedComponents.map {
            DraftComponent(ingredient: $0.ingredient, quantity: $0.quantity, unit: $0.unit)
        }
    }

    private func save() {
        nameError = ""
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            nameError = "Name is required."
            return
        }

        // Check uniqueness (excluding self when editing)
        let duplicate = allTemplates.first {
            $0.name.lowercased() == trimmed.lowercased() && $0.id != template?.id
        }
        if duplicate != nil {
            nameError = "A template with this name already exists."
            return
        }

        if let existing = template {
            existing.name = trimmed
            // Replace components
            for old in existing.components ?? [] { context.delete(old) }
            existing.components = makeComponents()
        } else {
            let newTemplate = MealTemplate(name: trimmed)
            newTemplate.components = makeComponents()
            context.insert(newTemplate)
        }

        dismiss()
    }

    private func makeComponents() -> [TemplateComponent] {
        components.enumerated().compactMap { idx, draft in
            guard let ingredient = draft.ingredient else { return nil }
            return TemplateComponent(ingredient: ingredient, quantity: draft.quantity, unit: draft.unit, sortOrder: idx)
        }
    }
}

// MARK: - Draft model (in-memory while editing)

struct DraftComponent: Identifiable {
    var id = UUID()
    var ingredient: Ingredient?
    var quantity: Double
    var unit: QuantityUnit
}

private struct DraftComponentRow: View {
    @Binding var component: DraftComponent

    var body: some View {
        HStack {
            Text(component.ingredient?.name ?? "Unknown")
            Spacer()
            TextField("qty", value: $component.quantity, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 60)
            Picker("", selection: $component.unit) {
                ForEach(QuantityUnit.allCases, id: \.self) { u in
                    Text(u.abbreviation).tag(u)
                }
            }
            .labelsHidden()
            .frame(width: 50)
        }
    }
}
