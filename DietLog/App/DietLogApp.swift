import SwiftUI
import SwiftData

@main
struct DietLogApp: App {
    let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                Ingredient.self,
                TemplateComponent.self,
                MealTemplate.self,
                MealEntry.self,
                DayLog.self,
            ])
            // Use CloudKit if the user is signed into iCloud; local-only otherwise.
            let config = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .automatic
            )
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Fallback to local-only storage (e.g. CloudKit not available)
            do {
                let schema = Schema([
                    Ingredient.self,
                    TemplateComponent.self,
                    MealTemplate.self,
                    MealEntry.self,
                    DayLog.self,
                ])
                let localConfig = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
                container = try ModelContainer(for: schema, configurations: [localConfig])
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .modelContainer(container)
                .task {
                    await SeedLoader.loadIfNeeded(context: container.mainContext)
                }
        }
    }
}
