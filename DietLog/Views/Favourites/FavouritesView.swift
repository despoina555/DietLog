import SwiftUI
import SwiftData

struct FavouritesView: View {
    @Query(
        filter: #Predicate<MealTemplate> { $0.isFavourite },
        sort: \MealTemplate.name
    ) private var favourites: [MealTemplate]

    var body: some View {
        NavigationStack {
            Group {
                if favourites.isEmpty {
                    ContentUnavailableView(
                        "No Favourites",
                        systemImage: "star.slash",
                        description: Text("Star a meal template to add it here for quick access.")
                    )
                } else {
                    List(favourites) { template in
                        NavigationLink(destination: TemplateDetailView(template: template)) {
                            TemplateRowView(template: template)
                        }
                    }
                }
            }
            .navigationTitle("Favourites")
        }
    }
}
