import SwiftData
import SwiftUI
import Testing
@testable import DietLog

extension ViewTests {
    @MainActor
    struct DayViewTests {
        private let container: ModelContainer
        private let day: Date
        private var context: ModelContext { container.mainContext }

        init() throws {
            container = try makeInMemoryContainer()
            day = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 15)))
        }

        private func openDay() throws -> Screen {
            try Screen(container) { NavigationStack { DayView(date: day) } }
        }

        private func insertLog() -> DayLog {
            let log = DayLog(date: day)
            context.insert(log)
            return log
        }

        @discardableResult
        private func insertMeal(
            _ name: String, _ calories: Double, kind: EntryKind = .freeform, in log: DayLog
        ) -> MealEntry {
            let entry = MealEntry(slot: .lunch, kind: kind, displayName: name, caloriesSnapshot: calories)
            context.insert(entry)
            entry.dayLog = log
            return entry
        }

        @discardableResult
        private func insertTemplate(_ name: String, calories: Double, favourite: Bool = false) -> MealTemplate {
            let food = Ingredient(name: "\(name) base", unitType: .portion, caloriesPerUnit: calories)
            let template = MealTemplate(name: name, isFavourite: favourite)
            context.insert(food)
            context.insert(template)
            template.components = [TemplateComponent(ingredient: food, quantity: 1, unit: .portions)]
            return template
        }

        // MARK: - Day

        @Test("The day shows what was eaten and burned")
        func showsDay() async throws {
            let log = insertLog()
            log.steps = 5000
            insertMeal("Moussaka", 600, kind: .template, in: log)
            insertMeal("Pie", 1000, in: log)
            let run = ActivityEntry(activityName: "Running", caloriesPerHourSnapshot: 600, minutes: 30)
            context.insert(run)
            run.dayLog = log
            let screen = try openDay()
            defer { screen.close() }

            for text in ["Moussaka", "Pie", 1600.formatted(), "+100", "Running", "300 kcal", "(200 kcal)", "500 kcal burned"] {
                try await screen.waitFor(text)
            }
            #expect(try await screen.fieldText("0") == "5000")
        }

        @Test("Steps are saved while typing")
        func steps() async throws {
            let screen = try openDay()
            defer { screen.close() }
            try await screen.waitFor("No activities logged")

            try await screen.type("7500", into: "0")

            try await screen.waitFor("(300 kcal)")
            let logs = try context.all(DayLog.self)
            #expect(logs.map(\.steps) == [7500])
            #expect(logs.first?.date == day)
        }

        @Test("Pasted steps keep only the digits")
        func pastedSteps() async throws {
            let screen = try openDay()
            defer { screen.close() }
            try await screen.waitFor("No activities logged")

            try await screen.type("7.500", into: "0")

            try await screen.waitFor("(300 kcal)")
            #expect(try await screen.fieldText("0") == "7500")
            let logs = try context.all(DayLog.self)
            withKnownIssue("Cleaning up the text saves twice, and each save creates a log for the same day") {
                #expect(logs.count == 1)
            }
        }

        @Test("Meals and activities can be deleted", .needsSwipeActions)
        func delete() async throws {
            let log = insertLog()
            insertMeal("Pie", 1000, in: log)
            let run = ActivityEntry(activityName: "Running", caloriesPerHourSnapshot: 600, minutes: 30)
            context.insert(run)
            run.dayLog = log
            let screen = try openDay()
            defer { screen.close() }

            try await screen.swipe("Delete", on: "Pie")
            try await screen.waitUntilGone("Pie")
            try await screen.swipe("Delete", on: "Running")
            try await screen.waitFor("No activities logged")

            #expect(try context.all(MealEntry.self).isEmpty)
            #expect(try context.all(ActivityEntry.self).isEmpty)
        }

        // MARK: - Adding meals

        @Test("A meal can be typed in by hand")
        func addManually() async throws {
            let screen = try openDay()
            defer { screen.close() }

            try await screen.tap("Add", index: 2)  // breakfast, lunch, dinner
            try await screen.waitFor("Add to Dinner")
            try await screen.tap("Enter manually")
            try await screen.waitFor("Manual Entry")
            #expect(try await !screen.isEnabled("Add"))
            try await screen.type(" Pizza ", into: "e.g. Restaurant pasta")
            try await screen.type("850", into: "kcal")
            try await screen.tap("Add")

            try await screen.waitFor("Pizza")
            let entry = try #require(try context.all(MealEntry.self).first)
            #expect(entry.displayName == "Pizza")
            #expect(entry.caloriesSnapshot == 850)
            #expect(entry.slot == .dinner)
            #expect(entry.kind == .freeform)
            #expect(entry.dayLog?.date == day)
        }

        @Test("A meal can be added from a template")
        func addFromTemplate() async throws {
            insertTemplate("Risotto", calories: 400, favourite: true)
            insertTemplate("Sushi", calories: 300)
            let screen = try openDay()
            defer { screen.close() }

            try await screen.tap("Add")
            try await screen.waitFor("Favourites")
            try await screen.type("sus", into: "Search templates")
            try await screen.waitUntilGone("Risotto")
            try await screen.tap("Sushi")

            try await screen.waitFor("No activities logged")  // back on the day
            let entry = try #require(try context.all(MealEntry.self).first)
            #expect(entry.displayName == "Sushi")
            #expect(entry.caloriesSnapshot == 300)
            #expect(entry.slot == .breakfast)
            #expect(entry.kind == .template)
        }

        // MARK: - Editing meals

        @Test("A typed-in meal can be edited", .needsSwipeActions)
        func editManual() async throws {
            let pie = insertMeal("Pie", 1000, in: insertLog())
            let screen = try openDay()
            defer { screen.close() }

            try await screen.swipe("Edit", on: "Pie")
            try await screen.waitFor("Edit Entry")
            try await screen.type("", into: "Name")
            try await screen.tap("Save")
            #expect(screen.shows("Edit Entry"))  // an empty name is not saved
            #expect(pie.displayName == "Pie")

            try await screen.type("Small pie", into: "Name")
            try await screen.type("400", into: "kcal")
            try await screen.tap("Save")

            try await screen.waitUntilGone("Edit Entry")
            #expect(pie.displayName == "Small pie")
            #expect(pie.caloriesSnapshot == 400)
        }

        @Test("A template meal can be changed to another template")
        func editTemplate() async throws {
            insertTemplate("Sushi", calories: 300)
            let entry = insertMeal("Risotto", 400, kind: .template, in: insertLog())
            let screen = try Screen(container) { EditEntryView(entry: entry) }
            defer { screen.close() }

            try await screen.tap("Change Template")
            try await screen.waitFor("Choose Template")
            try await screen.tap("Sushi")

            try await screen.waitFor("Edit Entry")
            #expect(entry.displayName == "Sushi")
            #expect(entry.caloriesSnapshot == 300)
            try await screen.tap("Save")
            #expect(entry.displayName == "Sushi")
        }

        // MARK: - Activities

        @Test("An activity from the list is logged with its duration")
        func logActivity() async throws {
            let screen = try openDay()
            defer { screen.close() }

            try await screen.tap("Log activity")
            try await screen.type("kettlebell", into: "Search activities")
            try await screen.waitUntilGone("Battle ropes")
            try await screen.tap("Kettlebell training")
            try await screen.waitFor("Duration")
            #expect(try await !screen.isEnabled("Save"))
            try await screen.type("30", into: "Minutes")
            try await screen.waitFor("235 kcal")
            try await screen.tap("Save")

            try await screen.waitFor("Kettlebell training")
            let entry = try #require(try context.all(ActivityEntry.self).first)
            #expect(entry.activityName == "Kettlebell training")
            #expect(entry.minutes == 30)
            #expect(entry.caloriesBurned == 235)
            #expect(entry.dayLog?.date == day)
        }

        @Test("A custom activity needs a name, calories and minutes")
        func customActivity() async throws {
            var saved: [(String, Double, Int)] = []
            let screen = try Screen(container) { ActivityLoggingView { saved.append(($0, $1, $2)) } }
            defer { screen.close() }

            try await screen.tap("Custom activity")
            try await screen.type(" Trampoline ", into: "e.g. Trampoline")
            try await screen.type("240", into: "kcal/h")
            #expect(try await !screen.isEnabled("Save"))
            try await screen.type("15", into: "Minutes")
            try await screen.waitFor("60 kcal")
            try await screen.tap("Save")

            #expect(saved.count == 1)
            #expect(saved.first?.0 == "Trampoline")
            #expect(saved.first?.1 == 240)
            #expect(saved.first?.2 == 15)
        }
    }
}
