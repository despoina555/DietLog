import PDFKit
import SwiftData
import SwiftUI
import Testing
@testable import DietLog

extension ViewTests {
    @MainActor
    struct CalendarViewTests {
        @Test("Tapping a day opens it")
        func openDay() async throws {
            let container = try makeInMemoryContainer()
            let day = try #require(Calendar.current.date(bySetting: .day, value: 15, of: firstOfThisMonth()))
            let log = DayLog(date: day)
            let entry = MealEntry(slot: .lunch, kind: .freeform, displayName: "Pie", caloriesSnapshot: 987)
            container.mainContext.insert(log)
            container.mainContext.insert(entry)
            entry.dayLog = log
            let screen = try Screen(container) { CalendarView() }
            defer { screen.close() }

            try await screen.tap("987")

            try await screen.waitFor("Pie")
            #expect(screen.shows(day.formatted(.dateTime.weekday(.wide).day().month())))
        }

        @Test("The arrows change the month and Today opens the current day")
        func changeMonth() async throws {
            let screen = try Screen(makeInMemoryContainer()) { CalendarView() }
            defer { screen.close() }
            func title(_ offset: Int) throws -> String {
                try #require(Calendar.current.date(byAdding: .month, value: offset, to: firstOfThisMonth()))
                    .formatted(.dateTime.month(.wide).year())
            }

            try await screen.waitFor(try title(0))
            try await screen.tap("Back")
            try await screen.waitFor(try title(-1))
            try await screen.tap("Forward")
            try await screen.tap("Forward")
            try await screen.waitFor(try title(1))
            try await screen.tap("Today")
            try await screen.waitFor(Date.now.formatted(.dateTime.weekday(.wide).day().month()))
        }

        private func firstOfThisMonth() throws -> Date {
            try #require(Calendar.current.dateInterval(of: .month, for: .now)?.start)
        }
    }

    @MainActor
    struct SettingsViewTests {
        @Test("Only a positive number changes the goal")
        func goal() async throws {
            let screen = try Screen(makeInMemoryContainer()) { SettingsView() }
            defer { screen.close() }
            try await screen.waitFor("1500")

            try await screen.type("2100", into: "kcal")
            #expect(screen.defaults.double(forKey: "dailyCalorieGoal") == 2100)

            for invalid in ["0", "abc", ""] {
                try await screen.type(invalid, into: "kcal")
                #expect(screen.defaults.double(forKey: "dailyCalorieGoal") == 2100)
            }
        }
    }

    @MainActor
    struct CalorieSummaryTests {
        @Test("The summary shows what is left or over", arguments: [
            (1200.0, 1500.0, "300 remaining"), (1500, 1500, "0 remaining"), (1800, 1500, "+300"), (100, 0, "+100"),
        ])
        func summary(total: Double, goal: Double, text: String) async throws {
            let screen = try Screen(makeInMemoryContainer()) { DailyCalorieSummaryView(total: total, goal: goal) }
            defer { screen.close() }
            try await screen.waitFor(text)
        }
    }

    @MainActor
    struct ExportViewTests {
        private let container: ModelContainer
        private let calendar = Calendar.current

        init() throws { container = try makeInMemoryContainer() }

        private func insertMeal(_ name: String, daysAgo: Int) throws {
            let log = DayLog(date: try #require(calendar.date(byAdding: .day, value: -daysAgo, to: .now)))
            let entry = MealEntry(slot: .lunch, kind: .freeform, displayName: name, caloriesSnapshot: 321)
            container.mainContext.insert(log)
            container.mainContext.insert(entry)
            entry.dayLog = log
        }

        @Test("The PDF has the meals of the chosen week only")
        func export() async throws {
            try insertMeal("Moussaka", daysAgo: 1)
            try insertMeal("Oldpie", daysAgo: 30)
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Exports")
            try? FileManager.default.removeItem(at: folder)
            let screen = try Screen(container) { ExportView() }
            defer { screen.close() }
            try await screen.waitFor("Days in range")

            try await screen.tap("Export PDF")

            func files() -> [URL] {
                (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            }
            try await screen.waitUntil("the PDF to be written") { !files().isEmpty }
            let file = try #require(files().first)
            #expect(file.lastPathComponent.hasPrefix("DietLog_"))
            let text = try #require(PDFDocument(url: file)?.string)
            #expect(text.contains("Moussaka (321)"))
            #expect(!text.contains("Oldpie"))
        }

        @Test("The start date cannot be after the end date")
        func invalidRange() async throws {
            let screen = try Screen(container) { ExportView() }
            defer { screen.close() }
            let error = "Start date must be before or equal to end date."
            #expect(try await screen.isEnabled("Export PDF"))

            try await screen.setDate(try #require(calendar.date(byAdding: .day, value: 3, to: .now)), picker: 0)
            try await screen.waitFor(error)
            #expect(try await !screen.isEnabled("Export PDF"))

            try await screen.setDate(.now, picker: 0)  // the same day twice is a valid range
            try await screen.waitUntilGone(error)
            #expect(try await screen.isEnabled("Export PDF"))
        }
    }
}
