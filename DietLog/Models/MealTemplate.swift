import Foundation
import SwiftData

@Model
final class MealTemplate {
    var id: UUID = UUID()
    var name: String = ""
    var isFavourite: Bool = false
    var createdAt: Date = Date()

    // MARK: - Relationships
    @Relationship(deleteRule: .cascade)
    var components: [TemplateComponent]? = []

    init(name: String, isFavourite: Bool = false) {
        self.id = UUID()
        self.name = name
        self.isFavourite = isFavourite
        self.createdAt = Date()
    }

    /// Total calories calculated from all components.
    var totalCalories: Double {
        (components ?? []).reduce(0) { $0 + $1.calories }
    }

    /// Components sorted by their defined order.
    var sortedComponents: [TemplateComponent] {
        (components ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }
}
