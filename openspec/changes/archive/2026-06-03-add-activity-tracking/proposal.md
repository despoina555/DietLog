## Why

DietLog currently tracks calorie intake but not energy expenditure. To get a fuller picture of each
day, the user wants to log fitness activities (with duration) alongside meals and see how many
calories were burned. Adding this now establishes the model and UI patterns before more advanced
features (net calories, templates, HealthKit) are considered.

## What Changes

- Add a seedable catalog of activities (name + calories burned per hour), loaded from a bundled
  JSON, mirroring how ingredients are seeded today.
- Allow the user to log an activity entry for a given day by picking a seeded activity OR entering a
  custom one (name + cal/hour), plus duration in minutes.
- Compute calories burned per entry as `caloriesPerHour * minutes / 60`, snapshotted on the entry so
  later edits to the catalog don't retroactively change history.
- Track a daily step count on each `DayLog` and compute burned calories from steps using a constant
  calories-per-step rate. Steps are part of the day's total burned calories.
- Extend `DayLog` with an `activities` relationship (cascade delete), parallel to meal `entries`,
  plus a `steps` field.
- Surface a new "Activity" section in the day view showing logged entries, a steps row with its
  computed burn, and a combined total calories burned (entries + steps). Burned calories are
  displayed **separately** from intake — no net/offset math in v1.
- Allow swipe-to-delete on activity entries, including custom ones, matching meal entry behavior.

## Capabilities

### New Capabilities

- `activity-tracking`: Logging fitness activities against a day, including a seeded activity
  catalog, custom entries, per-entry calorie-burn calculation, and day-level totals.

### Modified Capabilities

<!-- None — calorie-tracking, meal-logging, and pdf-export are unchanged in v1.
     Burned calories are shown separately, not subtracted from intake totals. -->

## Impact

- **New models**: `Activity` (catalog item), `ActivityEntry` (SwiftData `@Model` attached to
  `DayLog`).
- **DayLog**: gains an `activities: [ActivityEntry]?` relationship with `.cascade` delete, plus a
  `steps: Int` field with a computed `stepsCaloriesBurned`.
- **New resource**: `DietLog/Resources/activities_seed.json` (~15-25 common activities with cal/hour
  rates).
- **SeedLoader**: gains an activity-seeding entry point parallel to ingredient seeding.
- **New views**: an activity-logging flow under `Views/Logging/` and an activity section (with steps
  input) in `Views/Day/`.
- **Out of scope (v1)**: net-calorie math, activity templates/favourites, intensity/heart-rate
  adjustments, HealthKit integration, PDF export changes.
