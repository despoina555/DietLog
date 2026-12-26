import Foundation
import SwiftData

@Model
final class DayLog {
    /// Approximate calories burned per step for a ~70 kg adult at light/moderate pace.
    static let caloriesPerStep: Double = 0.04

    var id: UUID = UUID()
    /// Stored as midnight UTC for the given calendar day.
    var date: Date = Date()
    var steps: Int = 0

    // MARK: - Relationships
    @Relationship(deleteRule: .cascade)
    var entries: [MealEntry]? = []

    @Relationship(deleteRule: .cascade)
    var activities: [ActivityEntry]? = []

    init(date: Date) {
        self.id = UUID()
        self.date = Calendar.current.startOfDay(for: date)
    }

    /// All entries for a specific slot, sorted by log time.
    func entries(for slot: MealSlot) -> [MealEntry] {
        (entries ?? [])
            .filter { $0.slot == slot }
            .sorted { $0.loggedAt < $1.loggedAt }
    }

    /// Total calories for a specific slot.
    func totalCalories(for slot: MealSlot) -> Double {
        entries(for: slot).reduce(0) { $0 + $1.caloriesSnapshot }
    }

    /// Total calories across all slots.
    var totalCalories: Double {
        (entries ?? []).reduce(0) { $0 + $1.caloriesSnapshot }
    }

    var hasEntries: Bool {
        !(entries ?? []).isEmpty
    }

    // MARK: - Activity totals

    var sortedActivities: [ActivityEntry] {
        (activities ?? []).sorted { $0.loggedAt < $1.loggedAt }
    }

    var stepsCaloriesBurned: Double {
        Double(steps) * Self.caloriesPerStep
    }

    /// Sum of all `ActivityEntry.caloriesBurned` plus calories burned from steps.
    var totalCaloriesBurned: Double {
        let entriesBurn = (activities ?? []).reduce(0.0) { $0 + $1.caloriesBurned }
        return entriesBurn + stepsCaloriesBurned
    }

    /// True when the day has at least one meal, activity or step count. A `DayLog` can exist without any,
    /// because opening a day creates one.
    var isLogged: Bool {
        hasEntries || !(activities ?? []).isEmpty || steps > 0
    }
}

// MARK: - Calendar helpers

extension Date {
    /// Returns midnight of this date in the current calendar.
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    /// Returns true if this date is the same calendar day as `other`.
    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }
}
