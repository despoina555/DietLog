import Foundation
import SwiftData

@Model
final class ActivityEntry {
    var id: UUID = UUID()
    var loggedAt: Date = Date()
    /// Snapshot of the activity name at time of logging.
    var activityName: String = ""
    /// Snapshot of the calories-per-hour rate at time of logging.
    var caloriesPerHourSnapshot: Double = 0.0
    var minutes: Int = 0

    // MARK: - Relationships
    @Relationship(inverse: \DayLog.activities)
    var dayLog: DayLog? = nil

    init(
        activityName: String,
        caloriesPerHourSnapshot: Double,
        minutes: Int,
        loggedAt: Date = Date()
    ) {
        self.id = UUID()
        self.activityName = activityName
        self.caloriesPerHourSnapshot = caloriesPerHourSnapshot
        self.minutes = minutes
        self.loggedAt = loggedAt
    }

    var caloriesBurned: Double {
        caloriesPerHourSnapshot * Double(minutes) / 60.0
    }
}
