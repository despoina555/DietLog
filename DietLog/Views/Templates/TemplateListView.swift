import SwiftUI
import SwiftData

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \MealTemplate.name) private var templates: [MealTemplate]

    @State private var searchText = ""
    @State private var showAddForm = false

    private var filtered: [MealTemplate] {
        guard !searchText.isEmpty else { return templates }
        return templates.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { template in
                    NavigationLink(destination: TemplateDetailView(template: template)) {
                        TemplateRowView(template: template)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            context.delete(template)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            template.isFavourite.toggle()
                        } label: {
                            Label(
                                template.isFavourite ? "Unfavourite" : "Favourite",
                                systemImage: template.isFavourite ? "star.slash" : "star.fill"
                            )
                        }
                        .tint(.yellow)
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search templates")
            .navigationTitle("Meal Templates")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddForm = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddForm) {
                TemplateFormView()
            }
        }
    }
}

struct TemplateRowView: View {
    let template: MealTemplate

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(template.name)
                    .font(.body)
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
        .padding(.vertical, 2)
    }
}
