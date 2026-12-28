## Purpose

Manage reusable meals built from ingredients, with calories calculated from their components.

## Requirements

### Requirement: Create meal template
The user SHALL be able to create a named meal template composed of one or more ingredient components, each with a quantity and unit. The template name SHALL be unique within the user's library.

#### Scenario: Creating a template with ingredients
- **WHEN** the user enters a template name and adds at least one ingredient with a quantity
- **THEN** the template is saved and available for logging

#### Scenario: Duplicate template name
- **WHEN** the user attempts to save a template with a name that already exists
- **THEN** an error is shown and the template is not saved until the name is changed

---

### Requirement: Auto-calculated template calories
The total calories for a meal template SHALL be automatically calculated as the sum of calories contributed by each component, based on the ingredient's calorie reference and the component's quantity and unit.

#### Scenario: Calorie calculation for a weight-based component
- **WHEN** a template includes pasta (131 cal/100g) at 200g
- **THEN** that component contributes 262 calories to the template total

#### Scenario: Calorie calculation for a portion-based component
- **WHEN** a template includes wine (83 cal/100ml, 1 glass = 150ml) at 2 portions
- **THEN** that component contributes 249 calories to the template total

#### Scenario: Template total reflects all components
- **WHEN** a template has multiple components
- **THEN** the displayed total calories is the sum of all component calorie contributions

---

### Requirement: Edit meal template
The user SHALL be able to edit an existing meal template — rename it, add components, remove components, or change component quantities.

#### Scenario: Editing a component quantity
- **WHEN** the user changes the quantity of a component in a template
- **THEN** the template's total calorie count updates immediately

#### Scenario: Removing a component
- **WHEN** the user removes an ingredient component from a template
- **THEN** the component is deleted and the total calories recalculates

---

### Requirement: Delete meal template
The user SHALL be able to delete a meal template. Deleting a template SHALL NOT delete any meal log entries that were previously logged using that template.

#### Scenario: Deleting a template
- **WHEN** the user confirms deletion of a template
- **THEN** the template is removed from the library and past log entries referencing it retain their logged calorie values

---

### Requirement: Search meal templates
The user SHALL be able to search the template library by name. Search SHALL be case-insensitive and match any part of the name.

#### Scenario: Searching templates
- **WHEN** the user types "pasta" in the template search field
- **THEN** all templates whose name contains "pasta" (case-insensitive) are shown
