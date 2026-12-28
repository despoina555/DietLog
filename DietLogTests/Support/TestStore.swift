import Foundation
import SwiftData
@testable import DietLog

/// Creates an empty in-memory store, so tests never touch the app's real data.
@MainActor
func makeInMemoryContainer() throws -> ModelContainer {
    let schema = Schema([
        Ingredient.self,
        TemplateComponent.self,
        MealTemplate.self,
        MealEntry.self,
        DayLog.self,
        ActivityEntry.self,
    ])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return try ModelContainer(for: schema, configurations: [config])
}

extension ModelContext {
    func all<T: PersistentModel>(_ type: T.Type) throws -> [T] {
        try fetch(FetchDescriptor<T>())
    }
}
