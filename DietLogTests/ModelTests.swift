import Foundation
import SwiftData
import Testing
@testable import DietLog

struct EnumTests {
    @Test("Every case has the text shown in the app")
    func displayText() {
        #expect(UnitType.allCases.map(\.displayName) == ["Weight (g)", "Volume (ml)", "Portions"])
        #expect(QuantityUnit.allCases.map(\.abbreviation) == ["g", "ml", "×"])
        #expect(MealSlot.allCases.map(\.displayName) == ["Breakfast", "Lunch", "Dinner", "Snacks"])
    }

    @Test("Meal slots have their own icon and id")
    func slotIdentity() {
        #expect(Set(MealSlot.allCases.map(\.icon)).count == 4)
        #expect(Set(MealSlot.allCases.map(\.id)).count == 4)
    }
}

@MainActor
struct IngredientTests {
    @Test("Weight and volume are counted per 100")
    func weightAndVolume() {
        let rice = Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130)
        let wine = Ingredient(name: "Wine", unitType: .volume, caloriesPer100ml: 85)

        #expect(rice.calories(quantity: 250, unit: .grams) == 325)
        #expect(wine.calories(quantity: 200, unit: .millilitres) == 170)
    }

    @Test("Calories per unit win over the portion amount")
    func perUnit() {
        let egg = Ingredient(name: "Egg", unitType: .portion, caloriesPerUnit: 78, defaultPortionAmount: 60)

        #expect(egg.calories(quantity: 2, unit: .portions) == 156)
    }

    @Test("Portions use the portion amount when there are no calories per unit")
    func portionAmountFallback() {
        let rice = Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130, defaultPortionAmount: 200)
        let wine = Ingredient(name: "Wine", unitType: .volume, caloriesPer100ml: 80, defaultPortionAmount: 150)
        let egg = Ingredient(name: "Egg", unitType: .portion, defaultPortionAmount: 60)

        #expect(rice.calories(quantity: 2, unit: .portions) == 520)
        #expect(wine.calories(quantity: 1, unit: .portions) == 120)
        #expect(egg.calories(quantity: 1, unit: .portions) == 0)
    }

    @Test("Missing calorie values count as zero", arguments: QuantityUnit.allCases)
    func missingValues(unit: QuantityUnit) {
        #expect(Ingredient(name: "Water", unitType: .volume).calories(quantity: 100, unit: unit) == 0)
    }

    @Test("Each unit type has a matching quantity unit", arguments: [
        (UnitType.weight, QuantityUnit.grams), (.volume, .millilitres), (.portion, .portions),
    ])
    func defaultUnit(type: UnitType, unit: QuantityUnit) {
        let ingredient = Ingredient(name: "Food", unitType: .weight)
        ingredient.unitType = type
        #expect(ingredient.defaultQuantityUnit == unit)
    }

    @Test("An unknown stored unit type is read as weight")
    func unknownUnitType() {
        let ingredient = Ingredient(name: "Food", unitType: .volume)
        ingredient.unitTypeRaw = "barrel"
        #expect(ingredient.unitType == .weight)
    }
}

@MainActor
struct EntryTests {
    @Test("Slot and kind can be changed, and unknown stored values have a fallback")
    func mealEntrySlotAndKind() {
        let entry = MealEntry(slot: .lunch, kind: .freeform, displayName: "Soup", caloriesSnapshot: 200)
        entry.slot = .dinner
        entry.kind = .template
        #expect(entry.slotRaw == "dinner")
        #expect(entry.kindRaw == "template")

        entry.slotRaw = "brunch"
        entry.kindRaw = "guess"
        #expect(entry.slot == .breakfast)
        #expect(entry.kind == .freeform)
    }

    @Test("Burned calories depend on the minutes", arguments: [(0, 0.0), (30, 300.0), (90, 900.0)])
    func activityBurn(minutes: Int, burned: Double) {
        let entry = ActivityEntry(activityName: "Running", caloriesPerHourSnapshot: 600, minutes: minutes)
        #expect(entry.caloriesBurned == burned)
    }
}

@MainActor
struct MealTemplateTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws { container = try makeInMemoryContainer() }

    private func makeTemplate() -> (MealTemplate, rice: Ingredient) {
        let rice = Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130)
        let egg = Ingredient(name: "Egg", unitType: .portion, caloriesPerUnit: 78)
        let template = MealTemplate(name: "Egg rice")
        context.insert(rice)
        context.insert(egg)
        context.insert(template)
        template.components = [
            TemplateComponent(ingredient: egg, quantity: 2, unit: .portions, sortOrder: 1),
            TemplateComponent(ingredient: rice, quantity: 200, unit: .grams, sortOrder: 0),
        ]
        return (template, rice)
    }

    @Test("A template adds up its components and keeps their order")
    func totalAndOrder() {
        let (template, _) = makeTemplate()
        #expect(template.totalCalories == 416)
        #expect(template.sortedComponents.map { $0.ingredient?.name } == ["Rice", "Egg"])
    }

    @Test("A template without components has no calories")
    func emptyTemplate() {
        let template = MealTemplate(name: "Empty")
        template.components = nil
        #expect(template.totalCalories == 0)
        #expect(template.sortedComponents.isEmpty)
    }

    @Test("A component without an ingredient or a known unit still works")
    func componentFallbacks() {
        let component = TemplateComponent(
            ingredient: Ingredient(name: "Rice", unitType: .weight, caloriesPer100g: 130), quantity: 100, unit: .portions
        )
        component.unit = .millilitres
        #expect(component.unitRaw == "millilitres")
        component.unitRaw = "cups"
        #expect(component.unit == .grams)
        component.ingredient = nil
        #expect(component.calories == 0)
    }

    @Test("Deleting a template deletes its components but not the ingredients")
    func deleteTemplate() throws {
        let (template, _) = makeTemplate()
        try context.save()
        context.delete(template)
        try context.save()

        #expect(try context.all(TemplateComponent.self).isEmpty)
        #expect(try context.all(Ingredient.self).count == 2)
    }

    @Test("Deleting an ingredient removes it from templates")
    func deleteIngredient() throws {
        let (template, rice) = makeTemplate()
        try context.save()
        context.delete(rice)
        try context.save()

        #expect(template.sortedComponents.map { $0.ingredient?.name } == ["Egg"])
        #expect(template.totalCalories == 156)
    }
}

@MainActor
struct DayLogTests {
    private let container: ModelContainer
    private let log: DayLog
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try makeInMemoryContainer()
        log = DayLog(date: .now)
        container.mainContext.insert(log)
    }

    private func addMeal(_ name: String, _ slot: MealSlot, _ calories: Double, at seconds: TimeInterval = 0) {
        let entry = MealEntry(slot: slot, kind: .freeform, displayName: name, caloriesSnapshot: calories)
        entry.loggedAt = Date(timeIntervalSince1970: seconds)
        context.insert(entry)
        entry.dayLog = log
    }

    private func addActivity(_ name: String, minutes: Int, at seconds: TimeInterval = 0) {
        let entry = ActivityEntry(
            activityName: name, caloriesPerHourSnapshot: 600, minutes: minutes,
            loggedAt: Date(timeIntervalSince1970: seconds)
        )
        context.insert(entry)
        entry.dayLog = log
    }

    @Test("Meals are grouped by slot, oldest first")
    func mealsBySlot() {
        addMeal("Late lunch", .lunch, 300, at: 20)
        addMeal("Early lunch", .lunch, 200, at: 10)
        addMeal("Dinner", .dinner, 500)

        #expect(log.entries(for: .lunch).map(\.displayName) == ["Early lunch", "Late lunch"])
        #expect(log.totalCalories(for: .lunch) == 500)
        #expect(log.totalCalories(for: .snack) == 0)
        #expect(log.totalCalories == 1000)
    }

    @Test("Burned calories include activities and steps")
    func burned() {
        addActivity("Swimming", minutes: 30, at: 20)
        addActivity("Running", minutes: 60, at: 10)
        log.steps = 5000

        #expect(log.sortedActivities.map(\.activityName) == ["Running", "Swimming"])
        #expect(log.stepsCaloriesBurned == 200)
        #expect(log.totalCaloriesBurned == 1100)
    }

    @Test("A day only counts as logged when it has something in it")
    func isLogged() throws {
        #expect(!log.isLogged)
        log.steps = 1
        #expect(log.isLogged)

        log.steps = 0
        addActivity("Running", minutes: 10)
        #expect(log.isLogged)
        #expect(!log.hasEntries)

        addMeal("Soup", .lunch, 100)
        #expect(log.hasEntries)
    }

    @Test("Missing relationships count as empty")
    func missingRelationships() {
        log.entries = nil
        log.activities = nil
        #expect(!log.isLogged)
        #expect(log.totalCalories == 0)
        #expect(log.totalCaloriesBurned == 0)
        #expect(log.sortedActivities.isEmpty)
        #expect(log.entries(for: .lunch).isEmpty)
    }

    @Test("Deleting a day deletes what was logged on it")
    func deleteDay() throws {
        addMeal("Soup", .lunch, 100)
        addActivity("Running", minutes: 10)
        try context.save()
        context.delete(log)
        try context.save()

        #expect(try context.all(MealEntry.self).isEmpty)
        #expect(try context.all(ActivityEntry.self).isEmpty)
    }

    @Test("Dates are stored as the start of the day")
    func dates() throws {
        let calendar = Calendar.current
        let noon = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 12)))
        let nextDay = try #require(calendar.date(byAdding: .day, value: 1, to: noon))

        #expect(DayLog(date: noon).date == noon.startOfDay)
        #expect(noon.isSameDay(as: noon.startOfDay))
        #expect(!noon.isSameDay(as: nextDay))
    }
}

@MainActor
struct ActivityCatalogTests {
    @Test("Search ignores case and spaces around the text")
    func search() {
        let catalog = ActivityCatalog()
        #expect(catalog.search("kettlebell").isEmpty)
        catalog.loadIfNeeded()

        #expect(catalog.search("  KETTLEBELL ").map(\.name) == ["Kettlebell training"])
        #expect(catalog.search("   ") == catalog.activities)
        #expect(catalog.search("no such sport").isEmpty)
    }

    @Test("Loading twice keeps the same activities")
    func loadsOnce() {
        let catalog = ActivityCatalog()
        catalog.loadIfNeeded()
        let first = catalog.activities
        catalog.loadIfNeeded()
        #expect(catalog.activities == first)  // ids are new on every load
    }

    @Test("The category is optional, the calories are not")
    func decoding() throws {
        let activity = try JSONDecoder().decode(
            Activity.self, from: Data(#"{"name": "Chess", "caloriesPerHour": 90}"#.utf8)
        )
        #expect(activity.name == "Chess")
        #expect(activity.caloriesPerHour == 90)
        #expect(activity.category == nil)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Activity.self, from: Data(#"{"name": "Chess"}"#.utf8))
        }
        #expect(Activity(name: "Go", caloriesPerHour: 80, category: "Mind").category == "Mind")
    }
}
