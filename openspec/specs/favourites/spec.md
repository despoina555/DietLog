## Purpose

Let the user mark meal templates as favourites and reach them quickly.

## Requirements

### Requirement: Mark meal template as favourite
The user SHALL be able to mark any meal template as a favourite. Favourites are persisted and survive app restarts.

#### Scenario: Marking a favourite
- **WHEN** the user taps the favourite toggle on a meal template
- **THEN** the template is marked as favourite and the toggle reflects the new state

#### Scenario: Unmarking a favourite
- **WHEN** the user taps the favourite toggle on an already-favourite template
- **THEN** the template is removed from favourites

---

### Requirement: Favourites quick-access section
When adding a meal entry, the app SHALL present a Favourites section at the top of the template picker, showing only templates marked as favourite. This allows the user to log frequently eaten meals with minimal navigation.

#### Scenario: Favourites shown first in picker
- **WHEN** the user opens the template picker to add a meal entry
- **THEN** a "Favourites" section appears at the top listing all favourite templates before the full list

#### Scenario: Empty favourites section
- **WHEN** the user has no templates marked as favourite
- **THEN** the Favourites section is not shown and the full template list is displayed directly

---

### Requirement: Favourites list view
The app SHALL provide a dedicated Favourites view accessible from the main navigation, showing all favourite templates with their calorie totals.

#### Scenario: Viewing favourites
- **WHEN** the user navigates to the Favourites screen
- **THEN** all templates marked as favourite are listed with their names and calorie totals
