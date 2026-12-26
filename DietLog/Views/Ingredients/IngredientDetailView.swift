import SwiftUI
import SwiftData

struct IngredientDetailView: View {
    @Bindable var ingredient: Ingredient
    @State private var showEditForm = false

    var body: some View {
        List {
            Section("Calorie Information") {
                switch ingredient.unitType {
                case .weight:
                    LabeledContent("Per 100g", value: "\(Int(ingredient.caloriesPer100g ?? 0)) kcal")
                case .volume:
                    LabeledContent("Per 100ml", value: "\(Int(ingredient.caloriesPer100ml ?? 0)) kcal")
                case .portion:
                    LabeledContent("Per unit", value: "\(Int(ingredient.caloriesPerUnit ?? 0)) kcal")
                }
                LabeledContent("Unit type", value: ingredient.unitType.displayName)
            }

            if ingredient.unitType == .portion || ingredient.defaultPortionLabel != nil {
                Section("Portion Defaults") {
                    if let label = ingredient.defaultPortionLabel {
                        LabeledContent("Label", value: label)
                    }
                    if let amount = ingredient.defaultPortionAmount {
                        let unit = ingredient.unitType == .volume ? "ml" : "g"
                        LabeledContent("Amount", value: "\(Int(amount)) \(unit)")
                    }
                }
            }

            Section("Source") {
                LabeledContent("Type", value: ingredient.isSeeded ? "Built-in" : "Custom")
            }
        }
        .navigationTitle(ingredient.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showEditForm = true
                }
            }
        }
        .sheet(isPresented: $showEditForm) {
            IngredientFormView(ingredient: ingredient)
        }
    }
}
