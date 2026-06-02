## Context

DietLog is a SwiftData iOS app organized around a `DayLog` per calendar day that owns `MealEntry`
records via a cascade relationship. The ingredient catalog is seeded from
`Resources/ingredients_seed.json` via `Services/SeedLoader.swift`, and meals are logged through
views under `Views/Logging/` and rendered in `Views/Day/`.

The user wants the same shape of feature for fitness: a catalog of activities with calorie-burn
rates per hour, a logging flow that captures duration in minutes, and a day-level summary of
calories burned. Importantly, burned calories must remain visually separate from intake — v1
explicitly avoids any net-calorie math.

## Goals / Non-Goals

**Goals:**

- Mirror the existing meal-logging architecture so the codebase stays uniform (SwiftData `@Model`,
  seed JSON, snapshot semantics on entries, cascade delete on `DayLog`).
- Allow users to log activities from a curated seed list OR define a one-off custom activity
  inline (no second screen for custom-activity management).
- Snapshot the activity name and cal/hour rate onto each entry so the catalog can evolve without
  rewriting history.
- Show burned calories alongside — not subtracted from — intake totals on the day view.

**Non-Goals:**

- Net-calorie / TDEE math.
- Activity favourites or templates.
- Intensity / heart-rate / weight-adjusted burn formulas.
- HealthKit, Apple Watch, or any external import.
- PDF export changes.
- A separate "manage custom activities" screen.

## Decisions

### 1. `Activity` is a plain Swift struct, not a SwiftData `@Model`

The seed catalog is read-only at runtime, so persisting it via SwiftData adds migration surface area
without benefit. The catalog lives in memory (loaded once from JSON, like ingredients are today).
Custom activities entered during logging are NOT added to the catalog — they live only on the
`ActivityEntry` that captured them.

**Alternative considered**: Make `Activity` an `@Model` and persist custom ones. Rejected because
custom activities are typically one-offs, and we'd need a "manage activities" UI to clean them up.
Easy to revisit if users start re-typing the same custom activity repeatedly.

### 2. `ActivityEntry` snapshots name and cal/hour at log time

`MealEntry` already follows this pattern (`caloriesSnapshot`). It means editing the catalog later
doesn't silently change historical day totals.

```swift
@Model
final class ActivityEntry {
    var id: UUID
    var loggedAt: Date
    var activityName: String         // snapshot
    var caloriesPerHourSnapshot: Double  // snapshot
    var minutes: Int
    var dayLog: DayLog?              // inverse relationship
    var caloriesBurned: Double {
        caloriesPerHourSnapshot * Double(minutes) / 60.0
    }
}
```

### 3. `DayLog.activities` is a parallel relationship to `entries`

Adding `@Relationship(deleteRule: .cascade) var activities: [ActivityEntry]? = []` keeps the model
symmetric with meal entries and gives us free cascade-on-day-delete behavior. `totalCaloriesBurned`
is computed on `DayLog` the same way `totalCalories` is.

### 4. Custom activity is inline in the logging sheet

The logging sheet shows: a searchable list of seeded activities + a "Custom…" affordance. Choosing
custom reveals two extra fields (name, cal/hour) on the same sheet. This keeps the user one tap away
from logging in both the common case (seeded) and the long-tail case (custom), without introducing a
separate catalog-management screen.

### 5. Seed file lives next to `ingredients_seed.json`

`Resources/activities_seed.json` with the shape:

```json
[
  {
    "name": "Walking (moderate)",
    "caloriesPerHour": 280,
    "category": "Cardio"
  },
  {
    "name": "Running (5 mph / 12 min/mile)",
    "caloriesPerHour": 600,
    "category": "Cardio"
  },
  ...
]
```

`SeedLoader` gains a parallel `loadActivities()` method. Cal/hour values are reference numbers for
a ~70 kg adult — documented in the seed file header comment area (or a short README note) so the
user understands they're approximate.

### 6. Burned calories shown separately on the day view

The day view gets a new "Activity" section under the existing meal sections (or above the day
total — TBD by the UI pass). The day total continues to display **intake only**. A second number
labeled "Burned" sits next to it. No subtraction.

### 7. Steps are a `DayLog` field, not an `ActivityEntry`

Steps are inherently a daily aggregate, not a session with a start/end. Modeling them as an
`ActivityEntry` would force an awkward "minutes" value and a synthetic activity row. Instead,
`DayLog` gains:

```swift
var steps: Int = 0
static let caloriesPerStep: Double = 0.04  // ~70 kg adult, light/moderate pace
var stepsCaloriesBurned: Double { Double(steps) * Self.caloriesPerStep }
```

The day's `totalCaloriesBurned` then sums `ActivityEntry.caloriesBurned` plus `stepsCaloriesBurned`.
The 0.04 cal/step constant is a documented approximation; revisiting it (or making it weight-aware)
is a follow-up.

The day view exposes a single editable steps field (numeric input). Setting steps to 0 effectively
hides the contribution. No separate "log steps" sheet — entry is inline on the day view.

**Alternative considered**: Treat steps as a special seeded activity logged with `minutes = steps`
plus a unit toggle. Rejected as conceptually muddled and harder for the user to update incrementally
throughout the day.

### 8. Deleting entries applies uniformly to seeded and custom

`ActivityEntry` has no `isCustom` flag — once logged, a custom-sourced entry looks identical to a
seeded-sourced entry (just with a `caloriesPerHourSnapshot` the user typed in). Swipe-to-delete
therefore works the same way for both. The spec calls this out explicitly to avoid ambiguity.

## Risks / Trade-offs

- **Seed cal/hour rates are approximate** → Mitigated by labeling them as estimates and allowing
  custom override.
- **0.04 cal/step is a single-body-weight approximation** → Documented as an estimate; acceptable
  for v1 since users wanting accuracy can use a wearable's own number. Revisit when we add user
  profile / weight.
- **Snapshot-on-log means catalog updates don't backfill** → This is intentional (matches meal
  entries) but worth surfacing in any future "edit activity entry" flow.
- **No favourites yet means users may re-type custom activities** → Acceptable for v1; can be lifted
  into a follow-up change if real usage shows it's painful.
- **Burned-calories separation may feel incomplete to users expecting a deficit view** → Explicit
  user decision for v1; revisit when we add TDEE / goals.

## Migration Plan

- New SwiftData model (`ActivityEntry`) and new properties on `DayLog` (`activities` relationship,
  `steps` field). SwiftData will auto-migrate the schema; the new relationship defaults to an empty
  array and `steps` defaults to 0, so existing days remain valid.
- No data backfill required — historical days simply show zero burned calories and zero steps.
- Rollback: revert the migration by removing the model, relationship, and `steps` field. Any logged
  `ActivityEntry` rows and step counts would be lost; acceptable while the feature is new.
