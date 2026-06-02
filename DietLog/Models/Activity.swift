import Foundation

/// A catalog item describing a fitness activity and its approximate energy cost.
/// Loaded from `activities_seed.json` and held in memory; not persisted via SwiftData.
struct Activity: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let caloriesPerHour: Double
    let category: String?

    init(id: UUID = UUID(), name: String, caloriesPerHour: Double, category: String? = nil) {
        self.id = id
        self.name = name
        self.caloriesPerHour = caloriesPerHour
        self.category = category
    }

    enum CodingKeys: String, CodingKey {
        case name, caloriesPerHour, category
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.name = try c.decode(String.self, forKey: .name)
        self.caloriesPerHour = try c.decode(Double.self, forKey: .caloriesPerHour)
        self.category = try c.decodeIfPresent(String.self, forKey: .category)
    }
}
