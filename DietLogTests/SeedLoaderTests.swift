import Foundation
import SwiftData
import Testing
@testable import DietLog

@MainActor
struct SeedLoaderTests {
    private let container: ModelContainer
    private let defaults: UserDefaults

    init() throws {
        let schema = Schema([
            Ingredient.self,
            TemplateComponent.self,
            MealTemplate.self,
            MealEntry.self,
            DayLog.self,
            ActivityEntry.self,
        ])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        container = try ModelContainer(for: schema, configurations: [config])
        // A fresh, empty suite per test, so the seed version always starts at 0.
        defaults = try #require(UserDefaults(suiteName: "SeedLoaderTests-\(UUID().uuidString)"))
    }

    private func ingredientNames() throws -> [String] {
        try container.mainContext.fetch(FetchDescriptor<Ingredient>()).map(\.name)
    }

    @Test("A fresh install gets the whole food list")
    func freshInstallLoadsFoods() async throws {
        await SeedLoader.loadIfNeeded(context: container.mainContext, defaults: defaults)

        let names = try ingredientNames()
        #expect(names.count >= 157)
        #expect(names.contains("Tzatziki"))
        #expect(Set(names).count == names.count)
    }

    @Test("Updating keeps existing foods and does not duplicate them")
    func updateAddsOnlyMissingFoods() async throws {
        let existing = Ingredient(name: "Feta Cheese", unitType: .weight, caloriesPer100g: 999)
        container.mainContext.insert(existing)
        try container.mainContext.save()

        await SeedLoader.loadIfNeeded(context: container.mainContext, defaults: defaults)

        let feta = try container.mainContext.fetch(FetchDescriptor<Ingredient>())
            .filter { $0.name == "Feta Cheese" }
        #expect(feta.count == 1)
        #expect(feta.first?.caloriesPer100g == 999)
        #expect(try ingredientNames().contains("Tzatziki"))
    }

    @Test("The foods are only loaded once per seed version")
    func secondLaunchLoadsNothing() async throws {
        await SeedLoader.loadIfNeeded(context: container.mainContext, defaults: defaults)
        let tzatziki = try #require(try container.mainContext.all(Ingredient.self).first { $0.name == "Tzatziki" })
        container.mainContext.delete(tzatziki)
        try container.mainContext.save()

        await SeedLoader.loadIfNeeded(context: container.mainContext, defaults: defaults)

        #expect(try !ingredientNames().contains("Tzatziki"))
    }

    @Test("The activity list loads")
    func activitiesLoad() {
        #expect(SeedLoader.loadActivities().count >= 15)
    }
}
