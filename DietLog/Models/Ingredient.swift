import Foundation
import SwiftData

@Model
final class Ingredient {
    var id: UUID = UUID()
    var name: String = ""
    var unitTypeRaw: String = UnitType.weight.rawValue
    /// Calories per 100g (used when unitType == .weight)
    var caloriesPer100g: Double? = nil
    /// Calories per 100ml (used when unitType == .volume)
    var caloriesPer100ml: Double? = nil
    /// Calories per single unit/portion (used when unitType == .portion)
    var caloriesPerUnit: Double? = nil
    /// Human-readable label, e.g. "1 glass", "½ avocado"
    var defaultPortionLabel: String? = nil
    /// Default portion amount in base unit (ml or g). Nil for pure-count portions.
    var defaultPortionAmount: Double? = nil
    var isSeeded: Bool = false
    var createdAt: Date = Date()

    // MARK: - Relationships
    @Relationship(deleteRule: .cascade, inverse: \TemplateComponent.ingredient)
    var templateComponents: [TemplateComponent]? = []

    init(
        name: String,
        unitType: UnitType,
        caloriesPer100g: Double? = nil,
        caloriesPer100ml: Double? = nil,
        caloriesPerUnit: Double? = nil,
        defaultPortionLabel: String? = nil,
        defaultPortionAmount: Double? = nil,
        isSeeded: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.unitTypeRaw = unitType.rawValue
        self.caloriesPer100g = caloriesPer100g
        self.caloriesPer100ml = caloriesPer100ml
        self.caloriesPerUnit = caloriesPerUnit
        self.defaultPortionLabel = defaultPortionLabel
        self.defaultPortionAmount = defaultPortionAmount
        self.isSeeded = isSeeded
        self.createdAt = Date()
    }

    var unitType: UnitType {
        get { UnitType(rawValue: unitTypeRaw) ?? .weight }
        set { unitTypeRaw = newValue.rawValue }
    }

    /// Calories contributed by the given quantity in the given unit.
    func calories(quantity: Double, unit: QuantityUnit) -> Double {
        switch unit {
        case .grams:
            return ((caloriesPer100g ?? 0) / 100.0) * quantity
        case .millilitres:
            return ((caloriesPer100ml ?? 0) / 100.0) * quantity
        case .portions:
            if let perUnit = caloriesPerUnit {
                return perUnit * quantity
            }
            // fallback: use portion amount as ml/g base
            if let portionAmount = defaultPortionAmount {
                switch unitType {
                case .weight:
                    return ((caloriesPer100g ?? 0) / 100.0) * portionAmount * quantity
                case .volume:
                    return ((caloriesPer100ml ?? 0) / 100.0) * portionAmount * quantity
                case .portion:
                    return (caloriesPerUnit ?? 0) * quantity
                }
            }
            return 0
        }
    }

    /// The natural unit for this ingredient.
    var defaultQuantityUnit: QuantityUnit {
        switch unitType {
        case .weight: .grams
        case .volume: .millilitres
        case .portion: .portions
        }
    }
}
