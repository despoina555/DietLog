import SwiftUI
import SwiftData

struct ComponentPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Ingredient.name) private var ingredients: [Ingredient]

    let onAdd: (Ingredient, Double, QuantityUnit) -> Void

    @State private var searchText = ""
    @State private var selectedIngredient: Ingredient? = nil
    @State private var quantity: Double = 100
    @State private var unit: QuantityUnit = .grams
    @State private var showCreateForm = false

    private var filtered: [Ingredient] {
        guard !searchText.isEmpty else { return ingredients }
        return ingredients.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            if let ingredient = selectedIngredient {
                // Step 2: quantity input
                Form {
                    Section(ingredient.name) {
                        LabeledContent("Quantity") {
                            HStack {
                                TextField("Amount", value: $quantity, format: .number)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                Picker("", selection: $unit) {
                                    ForEach(QuantityUnit.allCases, id: \.self) { u in
                                        Text(u.abbreviation).tag(u)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 60)
                            }
                        }
                        LabeledContent("Calories") {
                            Text("\(Int(ingredient.calories(quantity: quantity, unit: unit))) kcal")
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let portionLabel = ingredient.defaultPortionLabel,
                       let portionAmount = ingredient.defaultPortionAmount {
                        Section {
                            Button("Use default: \(portionLabel)") {
                                quantity = 1
                                unit = .portions
                                _ = ingredient.calories(quantity: quantity, unit: unit)
                            }
                            .foregroundStyle(Color.accentColor)
                        } footer: {
                            Text("≈ \(Int(portionAmount)) \(ingredient.unitType == .volume ? "ml" : "g")")
                        }
                    }
                }
                .navigationTitle("Set Quantity")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Back") { selectedIngredient = nil }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            onAdd(ingredient, quantity, unit)
                            dismiss()
                        }
                    }
                }
                .onAppear {
                    // Pre-set the natural unit for this ingredient
                    unit = ingredient.defaultQuantityUnit
                    quantity = ingredient.defaultPortionAmount ?? 100
                }
            } else {
                // Step 1: ingredient search
                List {
                    ForEach(filtered) { ingredient in
                        Button {
                            selectedIngredient = ingredient
                        } label: {
                            IngredientPickerRow(ingredient: ingredient)
                        }
                        .foregroundStyle(.primary)
                    }

                    if !searchText.isEmpty {
                        Button {
                            showCreateForm = true
                        } label: {
                            Label(
                                filtered.isEmpty
                                    ? "Create \"\(searchText)\""
                                    : "Create new ingredient",
                                systemImage: "plus.circle.fill"
                            )
                            .foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search ingredients")
                .navigationTitle("Choose Ingredient")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showCreateForm = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
                .sheet(isPresented: $showCreateForm) {
                    IngredientFormView(prefillName: searchText)
                }
            }
        }
    }
}

private struct IngredientPickerRow: View {
    let ingredient: Ingredient

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ingredient.name)
            Text(unitSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var unitSummary: String {
        switch ingredient.unitType {
        case .weight:   "\(Int(ingredient.caloriesPer100g ?? 0)) kcal/100g"
        case .volume:   "\(Int(ingredient.caloriesPer100ml ?? 0)) kcal/100ml"
        case .portion:  "\(Int(ingredient.caloriesPerUnit ?? 0)) kcal/\(ingredient.defaultPortionLabel ?? "unit")"
        }
    }
}
