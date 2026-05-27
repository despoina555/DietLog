import Foundation

enum UnitType: String, Codable, CaseIterable {
    case weight = "weight"
    case volume = "volume"
    case portion = "portion"

    var displayName: String {
        switch self {
        case .weight: "Weight (g)"
        case .volume: "Volume (ml)"
        case .portion: "Portions"
        }
    }
}

enum QuantityUnit: String, Codable, CaseIterable {
    case grams = "grams"
    case millilitres = "millilitres"
    case portions = "portions"

    var abbreviation: String {
        switch self {
        case .grams: "g"
        case .millilitres: "ml"
        case .portions: "×"
        }
    }
}

enum MealSlot: String, Codable, CaseIterable {
    case breakfast = "breakfast"
    case lunch = "lunch"
    case dinner = "dinner"
    case snack = "snack"

    var displayName: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snack: "Snacks"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        case .snack: "leaf.fill"
        }
    }
}
