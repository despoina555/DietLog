import SwiftData
import SwiftUI
import Testing
@testable import DietLog

private let namePlaceholder = "e.g. Pasta, Red Wine, Avocado"
private let labelPlaceholder = "e.g. 1 glass, ½ avocado"

extension ViewTests {
    @MainActor
    struct IngredientViewTests {
        private let container: ModelContainer
        private var context: ModelContext { container.mainContext }

        init() throws { container = try makeInMemoryContainer() }

        private func insertExamples() {
            context.insert(Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130))
            context.insert(Ingredient(name: "Wine", unitType: .volume, caloriesPer100ml: 85, isSeeded: true))
            context.insert(Ingredient(
                name: "Egg", unitType: .portion, caloriesPerUnit: 78, defaultPortionLabel: "1 egg"
            ))
        }

        @Test("The list shows calories in each ingredient's own unit")
        func listShowsUnits() async throws {
            insertExamples()
            let screen = try Screen(container) { IngredientListView() }
            defer { screen.close() }

            try await screen.waitFor("130 kcal / 100g")
            try await screen.waitFor("85 kcal / 100ml")
            try await screen.waitFor("78 kcal / 1 egg")
        }

        @Test("Searching the list hides other ingredients")
        func search() async throws {
            insertExamples()
            let screen = try Screen(container) { IngredientListView() }
            defer { screen.close() }
            try await screen.waitFor("Rice")

            try await screen.type("wIn", into: "Search ingredients")

            try await screen.waitUntilGone("Rice")
            #expect(screen.shows("Wine"))
        }

        @Test("Only the user's own ingredients can be deleted", .needsSwipeActions)
        func delete() async throws {
            insertExamples()
            let screen = try Screen(container) { IngredientListView() }
            defer { screen.close() }
            try await screen.waitFor("Wine")
            #expect(!screen.swipeActions(on: "Wine").contains("Delete"))

            try await screen.swipe("Delete", on: "Rice")

            try await screen.waitUntilGone("Rice")
            #expect(try Set(context.all(Ingredient.self).map(\.name)) == ["Wine", "Egg"])
        }

        @Test("Adding an ingredient from the list saves it")
        func add() async throws {
            let screen = try Screen(container) { IngredientListView() }
            defer { screen.close() }

            try await screen.tap("Add")
            try await screen.waitFor("New Ingredient")
            try await screen.type("  Juice ", into: namePlaceholder)
            try await screen.selectSegment("Volume (ml)")
            try await screen.type("45.5", into: "kcal")
            try await screen.type("1 glass", into: labelPlaceholder)
            try await screen.type("250", into: "ml")
            try await screen.tap("Save")

            try await screen.waitFor("45 kcal / 100ml")
            let juice = try #require(try context.all(Ingredient.self).first)
            #expect(juice.name == "Juice")
            #expect(juice.unitType == .volume)
            #expect(juice.caloriesPer100ml == 45.5)
            #expect(juice.caloriesPer100g == nil)
            #expect(juice.defaultPortionLabel == "1 glass")
            #expect(juice.defaultPortionAmount == 250)
            #expect(!juice.isSeeded)
        }

        @Test("A name is required")
        func nameRequired() async throws {
            let screen = try Screen(container) { IngredientFormView(prefillName: "Tofu") }
            defer { screen.close() }
            #expect(try await screen.fieldText(namePlaceholder) == "Tofu")

            try await screen.type("   ", into: namePlaceholder)
            try await screen.tap("Save")

            try await screen.waitFor("Please enter a name and calorie value.")
            #expect(try context.all(Ingredient.self).isEmpty)
        }

        @Test("Editing from the list updates the ingredient")
        func edit() async throws {
            let egg = Ingredient(name: "Egg", unitType: .portion, caloriesPerUnit: 78, defaultPortionLabel: "1 egg")
            context.insert(egg)
            let screen = try Screen(container) { IngredientListView() }
            defer { screen.close() }

            try await screen.tap("Edit")
            try await screen.waitFor("Edit Ingredient")
            try await screen.type("Big egg", into: namePlaceholder)
            try await screen.type("90", into: "kcal")
            try await screen.type("", into: labelPlaceholder)
            try await screen.tap("Save")

            try await screen.waitFor("90 kcal / 1 unit")
            #expect(egg.name == "Big egg")
            #expect(egg.caloriesPerUnit == 90)
            #expect(egg.defaultPortionLabel == nil)
            #expect(try context.all(Ingredient.self).count == 1)
        }

        @Test("A built-in ingredient keeps its name and unit type")
        func editSeeded() async throws {
            let wine = Ingredient(name: "Wine", unitType: .volume, caloriesPer100ml: 85, isSeeded: true)
            context.insert(wine)
            let screen = try Screen(container) { IngredientFormView(ingredient: wine) }
            defer { screen.close() }

            try await screen.type("90", into: "kcal")
            #expect(!screen.shows("Unit Type"))
            try await screen.tap("Save")

            #expect(wine.name == "Wine")
            #expect(wine.caloriesPer100ml == 90)
        }

        @Test("Saving without changes keeps decimal calories")
        func editKeepsDecimals() async throws {
            let tea = Ingredient(name: "Tea", unitType: .volume, caloriesPer100ml: 1.5)
            context.insert(tea)
            let screen = try Screen(container) { IngredientFormView(ingredient: tea) }
            defer { screen.close() }
            try await screen.waitFor("Edit Ingredient")

            try await screen.tap("Save")

            withKnownIssue("The form fills its fields with whole numbers, so 1.5 becomes 1") {
                #expect(tea.caloriesPer100ml == 1.5)
            }
        }

        @Test(
            "Calories can be typed with a decimal comma",
            .enabled(if: Locale.current.decimalSeparator == ",", "Only for regions that use a decimal comma")
        )
        func decimalComma() async throws {
            let tea = Ingredient(name: "Tea", unitType: .volume, caloriesPer100ml: 1)
            context.insert(tea)
            let screen = try Screen(container) { IngredientFormView(ingredient: tea) }
            defer { screen.close() }

            try await screen.type("1,5", into: "kcal")
            try await screen.tap("Save")

            withKnownIssue("The form only reads decimal points, so \"1,5\" is saved as no calories at all") {
                #expect(tea.caloriesPer100ml == 1.5)
            }
        }

        @Test("The details match the unit type", arguments: [
            (UnitType.weight, "Per 100g", "10 kcal", "50 g"),
            (.volume, "Per 100ml", "20 kcal", "50 ml"),
            (.portion, "Per unit", "30 kcal", "50 g"),
        ])
        func details(type: UnitType, title: String, calories: String, amount: String) async throws {
            let food = Ingredient(
                name: "Food", unitType: type, caloriesPer100g: 10, caloriesPer100ml: 20, caloriesPerUnit: 30,
                defaultPortionLabel: "1 bowl", defaultPortionAmount: 50, isSeeded: type == .weight
            )
            context.insert(food)
            let screen = try Screen(container) { NavigationStack { IngredientDetailView(ingredient: food) } }
            defer { screen.close() }

            for text in [title, calories, amount, "1 bowl", type == .weight ? "Built-in" : "Custom"] {
                try await screen.waitFor(text)
            }
            try await screen.tap("Edit")
            try await screen.waitFor("Edit Ingredient")
            try await screen.tap("Cancel")
            try await screen.waitFor("Calorie Information")
        }
    }
}
