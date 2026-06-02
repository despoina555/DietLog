import Foundation
import SwiftData

private struct SeedIngredient: Decodable {
    let name: String
    let unitType: String
    let caloriesPer100g: Double?
    let caloriesPer100ml: Double?
    let caloriesPerUnit: Double?
    let portionLabel: String?
    let portionAmount: Double?

    enum CodingKeys: String, CodingKey {
        case name, unitType, caloriesPer100g, caloriesPer100ml, caloriesPerUnit
        case portionLabel, portionAmount
    }
}

@MainActor
enum SeedLoader {
    private static let seedVersionKey = "ingredientSeedVersion"
    private static let currentSeedVersion = 1

    static func loadIfNeeded(context: ModelContext) async {
        let storedVersion = UserDefaults.standard.integer(forKey: seedVersionKey)
        guard storedVersion < currentSeedVersion else { return }

        guard let url = Bundle.main.url(forResource: "ingredients_seed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let seeds = try? JSONDecoder().decode([SeedIngredient].self, from: data)
        else {
            print("[SeedLoader] Could not load seed file")
            return
        }

        for seed in seeds {
            let unitType = UnitType(rawValue: seed.unitType) ?? .weight
            let ingredient = Ingredient(
                name: seed.name,
                unitType: unitType,
                caloriesPer100g: seed.caloriesPer100g,
                caloriesPer100ml: seed.caloriesPer100ml,
                caloriesPerUnit: seed.caloriesPerUnit,
                defaultPortionLabel: seed.portionLabel,
                defaultPortionAmount: seed.portionAmount,
                isSeeded: true
            )
            context.insert(ingredient)
        }

        do {
            try context.save()
            UserDefaults.standard.set(currentSeedVersion, forKey: seedVersionKey)
            print("[SeedLoader] Loaded \(seeds.count) seed ingredients")
        } catch {
            print("[SeedLoader] Save failed: \(error)")
        }
    }

    /// Decode the bundled activity catalog. Returns an empty array if the file
    /// cannot be read or parsed (catalog is non-essential — UI degrades to custom-only).
    static func loadActivities() -> [Activity] {
        guard let url = Bundle.main.url(forResource: "activities_seed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let activities = try? JSONDecoder().decode([Activity].self, from: data)
        else {
            print("[SeedLoader] Could not load activities seed file")
            return []
        }
        return activities
    }
}
