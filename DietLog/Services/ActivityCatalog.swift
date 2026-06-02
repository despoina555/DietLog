import Foundation
import Observation

/// In-memory store of seeded activities, loaded once at app launch.
@MainActor
@Observable
final class ActivityCatalog {
    private(set) var activities: [Activity] = []

    func loadIfNeeded() {
        guard activities.isEmpty else { return }
        activities = SeedLoader.loadActivities()
    }

    func search(_ query: String) -> [Activity] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return activities }
        return activities.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }
}
