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
    private static let currentSeedVersion = 2

    /// Inserts the bundled ingredients that are not in the store yet. Runs once per seed version, so
    /// bump `currentSeedVersion` whenever foods are added to `ingredients_seed.json`.
    static func loadIfNeeded(context: ModelContext, defaults: UserDefaults = .standard) async {
        let storedVersion = defaults.integer(forKey: seedVersionKey)
        guard storedVersion < currentSeedVersion else { return }

        guard let url = Bundle.main.url(forResource: "ingredients_seed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let seeds = try? JSONDecoder().decode([SeedIngredient].self, from: data)
        else {
            print("[SeedLoader] Could not load seed file")
            return
        }

        // Skip foods that already exist, so a new seed version only adds what is missing.
        let existingNames: Set<String>
        do {
            existingNames = Set(try context.fetch(FetchDescriptor<Ingredient>()).map { $0.name.lowercased() })
        } catch {
            print("[SeedLoader] Could not read existing ingredients: \(error)")
            return
        }
        let newSeeds = seeds.filter { !existingNames.contains($0.name.lowercased()) }

        for seed in newSeeds {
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
            defaults.set(currentSeedVersion, forKey: seedVersionKey)
            print("[SeedLoader] Loaded \(newSeeds.count) seed ingredients")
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
