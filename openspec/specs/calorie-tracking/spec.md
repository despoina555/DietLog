## Purpose

Add up the calories logged for each day and meal slot, and compare the daily total with the user's
calorie goal.

## Requirements

### Requirement: Daily calorie total
The app SHALL calculate and display the total calories logged for each day as the sum of all meal entries across all four slots.

#### Scenario: Daily total calculation
- **WHEN** the user has logged entries totalling 800 cal across Breakfast and Lunch
- **THEN** the day view displays 800 as the day's total calorie count

#### Scenario: Total updates on entry change
- **WHEN** the user adds, edits, or deletes a meal entry
- **THEN** the day's total calorie count updates immediately

---

### Requirement: Daily calorie goal
The app SHALL maintain a daily calorie goal (default: 1500 cal/day). The goal SHALL be displayed alongside the day's total calories to show progress. The user SHALL be able to change the goal value in Settings.

#### Scenario: Progress display below goal
- **WHEN** the user has logged 900 calories and the goal is 1500
- **THEN** the day view shows "900 / 1500 cal" with a visual indicator showing 60% progress

#### Scenario: Progress display at or above goal
- **WHEN** the user has logged 1600 calories and the goal is 1500
- **THEN** the day view shows the user is 100 cal over goal with a distinct visual treatment

#### Scenario: Changing the daily goal
- **WHEN** the user updates the calorie goal in Settings to 1800
- **THEN** all day views immediately reflect the new goal value

---

### Requirement: Per-slot calorie subtotals
The app SHALL display the calorie subtotal for each meal slot (Breakfast, Lunch, Dinner, Snacks) within the day view.

#### Scenario: Slot subtotal display
- **WHEN** the user has logged two items in Lunch totalling 450 cal
- **THEN** the Lunch section header shows "450 cal"

---

### Requirement: Calorie display on calendar
The calendar view SHALL display the total calories logged for each day that has entries, allowing the user to see their logging history at a glance.

#### Scenario: Calendar calorie preview
- **WHEN** the user views the calendar
- **THEN** each day with entries shows its total calorie count below or beside the date number
