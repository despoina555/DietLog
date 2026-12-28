## Purpose

Log what the user eats on each day in four meal slots, from a meal template or as a freeform entry, and
find any day through the calendar.

## Requirements

### Requirement: Calendar-based day navigation
The app SHALL present a calendar view showing all days. Days that have at least one meal entry SHALL be visually marked. The user SHALL be able to tap any day to open its day view.

#### Scenario: Day with entries marked on calendar
- **WHEN** the user has logged at least one meal entry on a given day
- **THEN** that day is marked with a visual indicator on the calendar

#### Scenario: Navigating to a day
- **WHEN** the user taps a day on the calendar
- **THEN** the day view opens showing Breakfast, Lunch, Dinner, and Snacks sections for that day

---

### Requirement: Four meal slots per day
Each day SHALL have exactly four meal slots: Breakfast, Lunch, Dinner, and Snacks. Each slot MAY contain zero or more meal entries. Entries within a slot are ordered by the time they were logged.

#### Scenario: Empty day view
- **WHEN** the user opens a day with no entries logged
- **THEN** all four slots are shown empty with an "Add" action available for each

#### Scenario: Multiple entries in a slot
- **WHEN** the user logs two items under Snacks
- **THEN** both entries appear in the Snacks section in the order they were logged

---

### Requirement: Log entry from meal template
The user SHALL be able to add a meal entry to a slot by selecting an existing meal template. The entry SHALL record the template name, the calorie total at time of logging, and the logged timestamp.

#### Scenario: Logging from a template
- **WHEN** the user selects a meal template and confirms
- **THEN** a new entry is added to the selected slot with the template's current calorie total

---

### Requirement: Log freeform meal entry
The user SHALL be able to add a meal entry by typing a name and entering an estimated calorie value, without selecting a template. This is for meals where ingredient-level detail is not known or not needed.

#### Scenario: Logging a freeform entry
- **WHEN** the user enters a name (e.g. "Restaurant pasta") and a calorie estimate (e.g. 650)
- **THEN** a new entry is added to the selected slot with the given name and calorie value

---

### Requirement: Edit and delete log entries
The user SHALL be able to edit or delete any meal entry on any day. Editing a freeform entry allows changing the name and calories. Editing a template entry allows changing which template is used.

#### Scenario: Deleting a log entry
- **WHEN** the user deletes a meal entry
- **THEN** the entry is removed from the day's slot and the day's total calories update

#### Scenario: Editing a freeform entry
- **WHEN** the user edits a freeform entry's calorie value
- **THEN** the day's total calories update to reflect the change

---

### Requirement: Today shortcut
The app SHALL provide a quick way to navigate directly to today's day view from any screen.

#### Scenario: Navigating to today
- **WHEN** the user taps the "Today" button
- **THEN** the calendar scrolls to today and today's day view opens
