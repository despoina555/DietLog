import SwiftUI
import SwiftData

struct IngredientFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    // Editing existing vs creating new
    var ingredient: Ingredient? = nil
    var prefillName: String = ""

    @State private var name = ""
    @State private var unitType: UnitType = .weight
    @State private var caloriesPer100g = ""
    @State private var caloriesPer100ml = ""
    @State private var caloriesPerUnit = ""
    @State private var portionLabel = ""
    @State private var portionAmount = ""
    @State private var showValidationError = false

    private var isEditing: Bool { ingredient != nil }
    private var isSeeded: Bool { ingredient?.isSeeded ?? false }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Pasta, Red Wine, Avocado", text: $name)
                        .disabled(isSeeded)
                }

                if !isSeeded {
                    Section("Unit Type") {
                        Picker("Type", selection: $unitType) {
                            ForEach(UnitType.allCases, id: \.self) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section("Calories") {
                    switch unitType {
                    case .weight:
                        LabeledContent("Per 100g") {
                            TextField("kcal", text: $caloriesPer100g)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                    case .volume:
                        LabeledContent("Per 100ml") {
                            TextField("kcal", text: $caloriesPer100ml)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                    case .portion:
                        LabeledContent("Per unit") {
                            TextField("kcal", text: $caloriesPerUnit)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }

                Section {
                    LabeledContent("Portion label") {
                        TextField("e.g. 1 glass, ½ avocado", text: $portionLabel)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Portion amount") {
                        TextField(unitType == .volume ? "ml" : "g", text: $portionAmount)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                } header: {
                    Text("Portion Defaults (optional)")
                } footer: {
                    Text("Used as the default when logging this ingredient by portion.")
                }

                if showValidationError {
                    Section {
                        Text("Please enter a name and calorie value.")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Ingredient" : "New Ingredient")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear { populateFromExisting() }
        }
    }

    private func populateFromExisting() {
        if ingredient == nil && !prefillName.isEmpty {
            name = prefillName
            return
        }
        guard let ingredient else { return }
        name = ingredient.name
        unitType = ingredient.unitType
        caloriesPer100g = ingredient.caloriesPer100g.map { "\(Int($0))" } ?? ""
        caloriesPer100ml = ingredient.caloriesPer100ml.map { "\(Int($0))" } ?? ""
        caloriesPerUnit = ingredient.caloriesPerUnit.map { "\(Int($0))" } ?? ""
        portionLabel = ingredient.defaultPortionLabel ?? ""
        portionAmount = ingredient.defaultPortionAmount.map { "\(Int($0))" } ?? ""
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else {
            showValidationError = true
            return
        }

        if let existing = ingredient {
            // Update existing
            if !isSeeded { existing.name = trimmedName }
            applyCalories(to: existing)
        } else {
            // Create new
            let newIngredient = Ingredient(
                name: trimmedName,
                unitType: unitType,
                isSeeded: false
            )
            applyCalories(to: newIngredient)
            context.insert(newIngredient)
        }

        dismiss()
    }

    private func applyCalories(to ingredient: Ingredient) {
        ingredient.unitType = unitType
        ingredient.caloriesPer100g = Double(caloriesPer100g)
        ingredient.caloriesPer100ml = Double(caloriesPer100ml)
        ingredient.caloriesPerUnit = Double(caloriesPerUnit)
        ingredient.defaultPortionLabel = portionLabel.isEmpty ? nil : portionLabel
        ingredient.defaultPortionAmount = Double(portionAmount)
    }
}
