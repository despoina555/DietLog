## Purpose

Manage the library of food ingredients: the bundled seed list, the calorie reference and portion
defaults of each ingredient, and the ingredients the user adds.

## Requirements

### Requirement: Seeded ingredient database on first launch
The app SHALL bundle a valid JSON seed file containing at least 150 common food ingredients with calorie data. On first launch, the app SHALL load this seed data into the local database. Subsequent launches SHALL NOT re-seed unless the bundled seed version is higher than the stored one. Loading a new seed version SHALL insert only the ingredients whose name is not in the database yet, ignoring case, and SHALL NOT change existing ingredients.

#### Scenario: First launch seed loading
- **WHEN** the app launches for the first time (no stored seed version in UserDefaults)
- **THEN** all bundled ingredients are inserted into the database with `isSeeded: true` and the current seed version is stored

#### Scenario: Subsequent launch skips seeding
- **WHEN** the app launches and the stored seed version equals the bundled one
- **THEN** the seed loading step is skipped and the app proceeds normally

#### Scenario: New seed version adds only missing ingredients
- **WHEN** the app launches with a higher bundled seed version and "Feta Cheese" is already in the database
- **THEN** the missing ingredients are inserted, and "Feta Cheese" is neither duplicated nor changed

### Requirement: Ingredient unit types
Each ingredient SHALL have exactly one unit type: weight (grams), volume (millilitres), or portion. The unit type determines how quantities are entered when logging or building meal templates.

#### Scenario: Weight-based ingredient
- **WHEN** an ingredient has unit type `.weight`
- **THEN** its calorie reference is expressed as calories per 100g and quantities are entered in grams

#### Scenario: Volume-based ingredient
- **WHEN** an ingredient has unit type `.volume`
- **THEN** its calorie reference is expressed as calories per 100ml and quantities are entered in millilitres

#### Scenario: Portion-based ingredient
- **WHEN** an ingredient has unit type `.portion`
- **THEN** its calorie reference is expressed as calories per unit and quantities are entered as a numeric count of units

---

### Requirement: Portion label and default amount
For portion-based ingredients, the app SHALL store a human-readable portion label (e.g. "1 glass", "½ avocado") and a default portion amount in the base unit (ml or g). The user SHALL be able to override the default portion amount per ingredient.

#### Scenario: Default portion displayed
- **WHEN** the user views a portion-based ingredient
- **THEN** the portion label and default amount are shown (e.g. "1 glass = 150 ml")

#### Scenario: User overrides portion amount
- **WHEN** the user edits the portion amount for an ingredient
- **THEN** the new amount is saved and used for future calorie calculations involving that ingredient

---

### Requirement: User-created ingredients
The user SHALL be able to create new custom ingredients not present in the seeded database. Custom ingredients SHALL support the same fields as seeded ingredients (name, unit type, calorie reference, optional portion label/amount).

#### Scenario: Creating a new ingredient
- **WHEN** the user taps "Add ingredient" and fills in name, unit type, and calorie value
- **THEN** the ingredient is saved with `isSeeded: false` and is immediately available for use in meal templates and logging

---

### Requirement: Ingredient search
The user SHALL be able to search the ingredient database by name. Search SHALL be case-insensitive and return results matching any part of the name.

#### Scenario: Partial name search
- **WHEN** the user types "av" in the ingredient search field
- **THEN** results include "Avocado" and any other ingredient whose name contains "av"

---

### Requirement: Ingredient edit and delete
The user SHALL be able to edit or delete custom ingredients (`isSeeded: false`). Seeded ingredients SHALL NOT be deletable but their portion defaults MAY be overridden.

#### Scenario: Editing a custom ingredient
- **WHEN** the user edits a custom ingredient's name or calorie value
- **THEN** the changes are saved and reflected in any meal templates that use this ingredient

#### Scenario: Attempting to delete a seeded ingredient
- **WHEN** the user attempts to delete a seeded ingredient
- **THEN** the delete action is not available (no delete button shown for seeded items)
