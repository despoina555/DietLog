import SwiftData
import SwiftUI
import Testing
@testable import DietLog

private let namePlaceholder = "e.g. Pasta Napoli"

extension ViewTests {
    @MainActor
    struct TemplateViewTests {
        private let container: ModelContainer
        private let rice = Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130)
        private var context: ModelContext { container.mainContext }

        init() throws {
            container = try makeInMemoryContainer()
            container.mainContext.insert(rice)
        }

        @discardableResult
        private func insertTemplate(_ name: String, grams: Double = 200, favourite: Bool = false) -> MealTemplate {
            let template = MealTemplate(name: name, isFavourite: favourite)
            context.insert(template)
            template.components = [TemplateComponent(ingredient: rice, quantity: grams, unit: .grams)]
            return template
        }

        // MARK: - List and favourites

        @Test("The list can be searched")
        func search() async throws {
            insertTemplate("Risotto")
            insertTemplate("Sushi")
            let screen = try Screen(container) { TemplateListView() }
            defer { screen.close() }
            try await screen.waitFor("Risotto, 260 kcal")

            try await screen.type("sush", into: "Search templates")

            try await screen.waitUntilGone("Risotto")
            #expect(screen.shows("Sushi"))
        }

        @Test("Swiping marks a favourite or deletes a template", .needsSwipeActions)
        func swipeActions() async throws {
            let risotto = insertTemplate("Risotto")
            insertTemplate("Sushi", favourite: true)
            let screen = try Screen(container) { TemplateListView() }
            defer { screen.close() }

            try await screen.swipe("Favourite", on: "Risotto")
            #expect(risotto.isFavourite)

            try await screen.swipe("Delete", on: "Sushi")
            try await screen.waitUntilGone("Sushi")
            #expect(try context.all(MealTemplate.self).map(\.name) == ["Risotto"])
        }

        @Test("Favourites only lists starred templates")
        func favourites() async throws {
            insertTemplate("Risotto")
            let sushi = insertTemplate("Sushi", favourite: true)
            let screen = try Screen(container) { FavouritesView() }
            defer { screen.close() }
            try await screen.waitFor("Sushi")
            #expect(!screen.shows("Risotto"))

            sushi.isFavourite = false
            try context.save()

            try await screen.waitFor("No Favourites")
        }

        // MARK: - Details

        @Test("The details show the ingredients and can change the favourite")
        func details() async throws {
            let template = insertTemplate("Risotto", grams: 150)
            template.components?.append(
                TemplateComponent(ingredient: rice, quantity: 12.5, unit: .grams, sortOrder: 1)
            )
            let screen = try Screen(container) { NavigationStack { TemplateDetailView(template: template) } }
            defer { screen.close() }

            try await screen.waitFor("150 g · 195 kcal")
            try await screen.waitFor("12.5 g · 16 kcal")
            try await screen.waitFor("211 kcal")

            try await screen.tap("Favo")  // "Favorite" or "Favourite", depending on the device language
            #expect(template.isFavourite)
        }

        // MARK: - Form

        @Test("A new template is built from picked ingredients")
        func create() async throws {
            let screen = try Screen(container) { TemplateListView() }
            defer { screen.close() }

            try await screen.tap("Add")
            try await screen.type(" Rice bowl ", into: namePlaceholder)
            try await screen.tap("Add Ingredient")
            try await screen.waitFor("Choose Ingredient")
            try await screen.tap("Rice")
            try await screen.waitFor("Set Quantity")
            try await screen.type("300", into: "Amount")
            try await screen.waitFor("390 kcal")
            try await screen.tap("Add")
            try await screen.waitFor("New Template")
            try await screen.waitFor("390 kcal")
            try await screen.tap("Save")

            try await screen.waitFor("Rice bowl, 390 kcal")
            let template = try #require(try context.all(MealTemplate.self).first)
            #expect(template.name == "Rice bowl")
            #expect(template.sortedComponents.map(\.quantity) == [300])
            #expect(template.sortedComponents.first?.unit == .grams)
        }

        @Test("Template names are required and unique")
        func nameRules() async throws {
            insertTemplate("Risotto")
            let screen = try Screen(container) { TemplateFormView() }
            defer { screen.close() }

            try await screen.tap("Save")
            try await screen.waitFor("Name is required.")

            try await screen.type("RISOTTO ", into: namePlaceholder)
            try await screen.tap("Save")
            try await screen.waitFor("A template with this name already exists.")
            #expect(try context.all(MealTemplate.self).count == 1)
        }

        @Test("Editing keeps the name and replaces the quantity")
        func edit() async throws {
            let template = insertTemplate("Risotto")
            let screen = try Screen(container) { NavigationStack { TemplateDetailView(template: template) } }
            defer { screen.close() }

            try await screen.tap("Edit")
            #expect(try await screen.fieldText(namePlaceholder) == "Risotto")
            try await screen.type("100", into: "qty")
            try await screen.tap("Save")

            try await screen.waitFor("100 g · 130 kcal")
            #expect(template.name == "Risotto")
            #expect(template.totalCalories == 130)
            try context.save()
            #expect(try context.all(TemplateComponent.self).count == 1)
        }

        // MARK: - Ingredient picker

        @Test("An ingredient's default portion can be used")
        func pickDefaultPortion() async throws {
            context.insert(Ingredient(
                name: "Wine", unitType: .volume, caloriesPer100ml: 80,
                defaultPortionLabel: "1 glass", defaultPortionAmount: 150
            ))
            var added: [(String, Double, QuantityUnit)] = []
            let screen = try Screen(container) {
                ComponentPickerView { added.append(($0.name, $1, $2)) }
            }
            defer { screen.close() }

            try await screen.tap("Rice")
            try await screen.tap("Back")
            try await screen.tap("Wine")
            try await screen.waitFor("120 kcal")
            #expect(try await screen.fieldText("Amount") == "150")
            try await screen.tap("Use default: 1 glass")
            try await screen.waitUntil("one portion to be set") { screen.shows("1") }
            try await screen.waitFor("120 kcal")
            try await screen.tap("Add")

            #expect(added.count == 1)
            #expect(added.first?.0 == "Wine")
            #expect(added.first?.1 == 1)
            #expect(added.first?.2 == .portions)
        }

        @Test("Picking a food that is counted in portions starts at one portion")
        func pickPortionFood() async throws {
            context.insert(Ingredient(
                name: "Egg", unitType: .portion, caloriesPerUnit: 78,
                defaultPortionLabel: "1 egg", defaultPortionAmount: 60
            ))
            let screen = try Screen(container) { ComponentPickerView { _, _, _ in } }
            defer { screen.close() }

            try await screen.tap("Egg")
            try await screen.waitFor("Set Quantity")

            let quantity = try await screen.fieldText("Amount")
            withKnownIssue("The 60 g weight of one egg is used as the number of eggs: 60 × 78 = 4680 kcal") {
                #expect(quantity == "1")
            }
        }

        @Test("A missing ingredient can be created with the searched name")
        func createFromSearch() async throws {
            let screen = try Screen(container) { ComponentPickerView { _, _, _ in } }
            defer { screen.close() }
            try await screen.waitFor("130 kcal/100g")

            try await screen.type("Tofu", into: "Search ingredients")
            try await screen.waitUntilGone("Rice")
            try await screen.tap("Create \"Tofu\"")

            #expect(try await screen.fieldText("e.g. Pasta, Red Wine, Avocado") == "Tofu")
            try await screen.type("76", into: "kcal")
            try await screen.tap("Save")

            try await screen.waitFor("76 kcal/100g")
        }
    }
}
