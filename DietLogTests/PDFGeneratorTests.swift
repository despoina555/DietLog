import Foundation
import PDFKit
import SwiftData
import Testing
@testable import DietLog

@MainActor
struct PDFGeneratorTests {
    private let container: ModelContainer
    private let start: Date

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
        start = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 1)))
    }

    private func date(daysAfterStart days: Int) throws -> Date {
        try #require(Calendar.current.date(byAdding: .day, value: days, to: start))
    }

    @discardableResult
    private func makeLog(daysAfterStart days: Int = 0, meals: [String] = [], steps: Int = 0) throws -> DayLog {
        let log = DayLog(date: try date(daysAfterStart: days))
        log.steps = steps
        container.mainContext.insert(log)
        for meal in meals {
            let entry = MealEntry(slot: .lunch, kind: .freeform, displayName: meal, caloriesSnapshot: 321)
            container.mainContext.insert(entry)
            entry.dayLog = log
        }
        try container.mainContext.save()
        return log
    }

    private func makePDF(_ logs: [DayLog], days: Int) throws -> PDFDocument {
        let data = PDFGenerator().generate(
            dayLogs: logs, from: start, to: try date(daysAfterStart: days - 1), goal: 2000
        )
        return try #require(PDFDocument(data: data))
    }

    @Test("A row shows the meals, the calories consumed and the calories burned")
    func rowShowsMealsAndTotals() throws {
        // 10,000 steps at 0.04 kcal per step = 400 kcal burned
        let log = try makeLog(meals: ["Moussaka", "Salad"], steps: 10_000)

        let pdf = try makePDF([log], days: 1)

        let table = try #require(pdf.page(at: 0)?.string)
        #expect(pdf.pageCount == 2)  // table + chart
        #expect(table.contains("Moussaka (321)"))
        #expect(table.contains("642 kcal"))
        #expect(table.contains("400 kcal"))
    }

    @Test("Days without anything logged are left out")
    func emptyDaysAreLeftOut() throws {
        let logged = try makeLog(meals: ["Moussaka"])
        let onlyOpened = try makeLog(daysAfterStart: 1)

        let withEmptyDay = try makePDF([logged, onlyOpened], days: 30)
        let withoutEmptyDay = try makePDF([logged], days: 30)

        #expect(withEmptyDay.pageCount == 2)
        #expect(withEmptyDay.page(at: 0)?.string == withoutEmptyDay.page(at: 0)?.string)
    }

    @Test("A period with nothing logged says so")
    func emptyPeriod() throws {
        let pdf = try makePDF([], days: 7)

        #expect(pdf.pageCount == 1)
        #expect(pdf.string?.contains("No entries logged in this period") == true)
    }

    @Test("A long table continues on the next page and repeats the header")
    func longTableContinues() throws {
        let logs = try (0..<60).map { try makeLog(daysAfterStart: $0, meals: ["Meal\($0)"]) }

        let pdf = try makePDF(logs, days: 60)

        #expect(pdf.pageCount > 2)
        #expect(pdf.page(at: 1)?.string?.contains("Total consumed") == true)
        #expect(pdf.string?.contains("Meal59") == true)
    }
}
