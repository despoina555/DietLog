import Foundation
import SwiftData

/// Represents whether an entry was logged from a template or entered freeform.
enum EntryKind: String, Codable {
    case template = "template"
    case freeform = "freeform"
}

@Model
final class MealEntry {
    var id: UUID = UUID()
    var slotRaw: String = MealSlot.breakfast.rawValue
    var kindRaw: String = EntryKind.freeform.rawValue
    /// Snapshot of template/meal name at time of logging.
    var displayName: String = ""
    /// Calorie snapshot stored at log time (not recalculated live).
    var caloriesSnapshot: Double = 0.0
    var loggedAt: Date = Date()
    var sortOrder: Int = 0

    // MARK: - Relationships
    @Relationship(inverse: \DayLog.entries)
    var dayLog: DayLog? = nil

    init(
        slot: MealSlot,
        kind: EntryKind,
        displayName: String,
        caloriesSnapshot: Double,
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.slotRaw = slot.rawValue
        self.kindRaw = kind.rawValue
        self.displayName = displayName
        self.caloriesSnapshot = caloriesSnapshot
        self.loggedAt = Date()
        self.sortOrder = sortOrder
    }

    var slot: MealSlot {
        get { MealSlot(rawValue: slotRaw) ?? .breakfast }
        set { slotRaw = newValue.rawValue }
    }

    var kind: EntryKind {
        get { EntryKind(rawValue: kindRaw) ?? .freeform }
        set { kindRaw = newValue.rawValue }
    }
}
