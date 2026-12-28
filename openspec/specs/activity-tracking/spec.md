## Purpose

Log fitness activities and daily steps, estimate the calories they burn, and show the burned calories
for each day separately from the calories eaten.

## Requirements

### Requirement: Seeded activity catalog

The system SHALL provide a built-in catalog of common fitness activities, each with a name, an
estimated calories-burned-per-hour value, and an optional category. The catalog SHALL be loaded once
at app launch from a bundled JSON resource and made available to the activity-logging UI.

#### Scenario: Catalog loads on first launch

- **WHEN** the app launches for the first time
- **THEN** the activity catalog is populated from the bundled seed file and contains at least 15
  activities

#### Scenario: Catalog is browsable when logging

- **WHEN** the user opens the activity-logging UI
- **THEN** the seeded activities are listed and searchable by name

### Requirement: Logging a seeded activity

The system SHALL allow the user to log an activity entry for a given `DayLog` by selecting an
activity from the seeded catalog and entering a duration in whole minutes greater than zero.

#### Scenario: Log a seeded activity for today

- **WHEN** the user selects "Running (5 mph)" from the catalog, enters 30 minutes, and confirms
- **THEN** a new `ActivityEntry` is persisted on today's `DayLog` with
  `activityName = "Running (5 mph)"`, `minutes = 30`, and `caloriesPerHourSnapshot` equal to the
  catalog value at the time of logging

#### Scenario: Zero or negative minutes is rejected

- **WHEN** the user attempts to save an activity entry with `minutes <= 0`
- **THEN** the save action is disabled or rejected with a validation message, and no entry is
  persisted

### Requirement: Logging a custom activity

The system SHALL allow the user to log a custom activity inline in the same logging flow by entering
a name and a calories-per-hour value, without requiring navigation to a separate catalog-management
screen.

#### Scenario: Custom activity is logged

- **WHEN** the user chooses the "Custom" option, enters a name "Trampoline" and 450 cal/hour, enters
  20 minutes, and confirms
- **THEN** a new `ActivityEntry` is persisted with `activityName = "Trampoline"`,
  `caloriesPerHourSnapshot = 450`, and `minutes = 20`

#### Scenario: Custom activity does not modify the seeded catalog

- **WHEN** the user logs a custom activity
- **THEN** the seeded catalog presented in future logging sessions is unchanged

### Requirement: Calories burned are snapshotted per entry

The system SHALL store, on each `ActivityEntry`, the activity name and the calories-per-hour value
used at the moment of logging, so that subsequent changes to the catalog do not retroactively alter
historical entries.

#### Scenario: Catalog change does not alter past entries

- **WHEN** an existing `ActivityEntry` was logged with `caloriesPerHourSnapshot = 600` and the
  seeded catalog later changes the value for that activity to 650
- **THEN** the existing entry's `caloriesPerHourSnapshot` remains 600 and its calculated
  `caloriesBurned` is unchanged

### Requirement: Calculating calories burned for an entry

The system SHALL compute the calories burned for an `ActivityEntry` as
`caloriesPerHourSnapshot * minutes / 60`, returning a `Double`.

#### Scenario: 30 minutes of a 600 cal/hour activity

- **WHEN** an entry has `caloriesPerHourSnapshot = 600` and `minutes = 30`
- **THEN** the computed `caloriesBurned` is 300.0

#### Scenario: 20 minutes of a 450 cal/hour activity

- **WHEN** an entry has `caloriesPerHourSnapshot = 450` and `minutes = 20`
- **THEN** the computed `caloriesBurned` is 150.0

### Requirement: Daily step count

The `DayLog` SHALL store a non-negative integer step count for the day, editable from the day view,
defaulting to zero for days with no value entered.

#### Scenario: Setting steps for a day

- **WHEN** the user enters 8000 in the day's steps field and commits the value
- **THEN** the `DayLog` persists `steps = 8000`

#### Scenario: Days without a step entry default to zero

- **WHEN** a `DayLog` is created or loaded and the user has not entered a steps value
- **THEN** the day's `steps` is 0

#### Scenario: Negative step values are rejected

- **WHEN** the user attempts to set a negative steps value
- **THEN** the value is rejected and the persisted `steps` is unchanged

### Requirement: Calculating calories burned from steps

The system SHALL compute calories burned from steps as `steps * caloriesPerStep`, where
`caloriesPerStep` is a documented constant of 0.04, returning a `Double`.

#### Scenario: 10000 steps

- **WHEN** a `DayLog` has `steps = 10000`
- **THEN** its `stepsCaloriesBurned` is 400.0

#### Scenario: Zero steps

- **WHEN** a `DayLog` has `steps = 0`
- **THEN** its `stepsCaloriesBurned` is 0.0

### Requirement: Day-level burned-calories total

The `DayLog` SHALL expose a computed total equal to the sum of `caloriesBurned` across all of its
`ActivityEntry` records plus its `stepsCaloriesBurned`, and SHALL expose this total separately from
the intake total.

#### Scenario: Sum of multiple activities and steps

- **WHEN** a `DayLog` contains entries with `caloriesBurned` of 300.0 and 150.0 and `steps = 5000` (
  200.0 burned from steps)
- **THEN** the day's total burned calories is 650.0

#### Scenario: Day with steps but no activity entries

- **WHEN** a `DayLog` has no `ActivityEntry` records and `steps = 10000`
- **THEN** the day's total burned calories is 400.0

#### Scenario: Day with no activities and no steps

- **WHEN** a `DayLog` has no `ActivityEntry` records and `steps = 0`
- **THEN** the day's total burned calories is 0.0

### Requirement: Day view shows burned calories separately from intake

The day view SHALL render an "Activity" section listing each `ActivityEntry` for that day, an
editable steps row showing both the count and its computed burn, and a combined total
burned-calories value displayed separately from the intake total. The system SHALL NOT subtract
burned calories from intake totals in v1.

#### Scenario: Day with meals, activities, and steps

- **WHEN** the user opens a day that has logged meals totaling 1800 kcal of intake, activity entries
  totaling 400 kcal burned, and 6000 steps (240 kcal burned)
- **THEN** the day view shows intake as 1800 kcal and burned as 640 kcal as two distinct values,
  with no displayed net or deficit

### Requirement: Deleting an activity entry

The system SHALL allow the user to delete any `ActivityEntry` — whether it was created from a seeded
activity or a custom one — from the day view via a swipe-to-delete gesture, mirroring the behavior
of `MealEntry` rows.

#### Scenario: Swipe to delete a seeded entry

- **WHEN** the user swipes an `ActivityEntry` row whose source was a seeded activity and confirms
  the delete action
- **THEN** the entry is removed from the `DayLog` and the burned-calories total updates accordingly

#### Scenario: Swipe to delete a custom entry

- **WHEN** the user swipes an `ActivityEntry` row whose source was a custom activity and confirms
  the delete action
- **THEN** the entry is removed from the `DayLog` and the burned-calories total updates accordingly

### Requirement: Activity entries are cascade-deleted with their day

The `DayLog`-to-`ActivityEntry` relationship SHALL use a cascade delete rule so that removing a
`DayLog` removes all its `ActivityEntry` records.

#### Scenario: Deleting a day removes its activities

- **WHEN** a `DayLog` containing one or more `ActivityEntry` records is deleted
- **THEN** all of that day's `ActivityEntry` records are also deleted
