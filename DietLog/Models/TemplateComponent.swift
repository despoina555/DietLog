import Foundation
import SwiftData

@Model
final class TemplateComponent {
    var id: UUID = UUID()
    var quantity: Double = 0.0
    var unitRaw: String = QuantityUnit.grams.rawValue
    var sortOrder: Int = 0

    // MARK: - Relationships
    var ingredient: Ingredient? = nil

    @Relationship(inverse: \MealTemplate.components)
    var template: MealTemplate? = nil

    init(ingredient: Ingredient, quantity: Double, unit: QuantityUnit, sortOrder: Int = 0) {
        self.id = UUID()
        self.ingredient = ingredient
        self.quantity = quantity
        self.unitRaw = unit.rawValue
        self.sortOrder = sortOrder
    }

    var unit: QuantityUnit {
        get { QuantityUnit(rawValue: unitRaw) ?? .grams }
        set { unitRaw = newValue.rawValue }
    }

    var calories: Double {
        ingredient?.calories(quantity: quantity, unit: unit) ?? 0
    }
}
