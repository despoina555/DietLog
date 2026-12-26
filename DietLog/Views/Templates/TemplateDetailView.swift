import SwiftUI
import SwiftData

struct TemplateDetailView: View {
    @Bindable var template: MealTemplate
    @Environment(\.modelContext) private var context
    @State private var showEditForm = false

    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(Int(template.totalCalories)) kcal")
                            .font(.title2.bold())
                    }
                    Spacer()
                    Button {
                        template.isFavourite.toggle()
                    } label: {
                        Image(systemName: template.isFavourite ? "star.fill" : "star")
                            .foregroundStyle(.yellow)
                            .font(.title2)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }

            Section("Ingredients") {
                ForEach(template.sortedComponents) { component in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(component.ingredient?.name ?? "Unknown")
                            Text("\(formattedQuantity(component)) · \(Int(component.calories)) kcal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle(template.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEditForm = true }
            }
        }
        .sheet(isPresented: $showEditForm) {
            TemplateFormView(template: template)
        }
    }

    private func formattedQuantity(_ component: TemplateComponent) -> String {
        let qty = component.quantity
        let unit = component.unit
        if qty == qty.rounded() {
            return "\(Int(qty)) \(unit.abbreviation)"
        }
        return String(format: "%.1f %@", qty, unit.abbreviation)
    }
}
