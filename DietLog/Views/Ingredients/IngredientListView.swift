import SwiftUI
import SwiftData

struct IngredientListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Ingredient.name) private var ingredients: [Ingredient]

    @State private var searchText = ""
    @State private var showAddForm = false
    @State private var editingIngredient: Ingredient? = nil

    private var filtered: [Ingredient] {
        guard !searchText.isEmpty else { return ingredients }
        return ingredients.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { ingredient in
                    HStack {
                        NavigationLink(destination: IngredientDetailView(ingredient: ingredient)) {
                            IngredientRowView(ingredient: ingredient)
                        }
                        Button {
                            editingIngredient = ingredient
                        } label: {
                            Image(systemName: "pencil")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }
                    .swipeActions(edge: .trailing) {
                        if !ingredient.isSeeded {
                            Button(role: .destructive) {
                                context.delete(ingredient)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search ingredients")
            .navigationTitle("Ingredients")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddForm) {
                IngredientFormView()
            }
            .sheet(item: $editingIngredient) { ingredient in
                IngredientFormView(ingredient: ingredient)
            }
        }
    }
}

private struct IngredientRowView: View {
    let ingredient: Ingredient

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ingredient.name)
                .font(.body)
            Text(caloriesSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var caloriesSummary: String {
        switch ingredient.unitType {
        case .weight:
            let cal = ingredient.caloriesPer100g ?? 0
            return "\(Int(cal)) kcal / 100g"
        case .volume:
            let cal = ingredient.caloriesPer100ml ?? 0
            return "\(Int(cal)) kcal / 100ml"
        case .portion:
            let cal = ingredient.caloriesPerUnit ?? 0
            let label = ingredient.defaultPortionLabel ?? "1 unit"
            return "\(Int(cal)) kcal / \(label)"
        }
    }
}
