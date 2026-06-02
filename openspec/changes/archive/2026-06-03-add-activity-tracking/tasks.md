## 1. Seed data

- [x] 1.1 Create `DietLog/Resources/activities_seed.json` with 15-25 common activities (cardio,
  strength, sports, daily-life) each with `name`, `caloriesPerHour`, and `category`
- [x] 1.2 Add the seed file to the Xcode bundle (project.yml / Resources group) so it ships with the
  app

## 2. Models

- [x] 2.1 Add `DietLog/Models/Activity.swift` as a plain `Codable` struct (`id`, `name`,
  `caloriesPerHour`, `category?`)
- [x] 2.2 Add `DietLog/Models/ActivityEntry.swift` as a SwiftData `@Model` with `id`, `loggedAt`,
  `activityName`, `caloriesPerHourSnapshot`, `minutes`, inverse `dayLog`, and a computed
  `caloriesBurned`
- [x] 2.3 Extend `DietLog/Models/DayLog.swift` with
  `@Relationship(deleteRule: .cascade) var activities: [ActivityEntry]? = []`, a
  `var steps: Int = 0` field, a `static let caloriesPerStep: Double = 0.04`, a `stepsCaloriesBurned`
  computed property, and a `totalCaloriesBurned` computed property that sums entry burns plus
  `stepsCaloriesBurned`
- [x] 2.4 Register `ActivityEntry` in the SwiftData `ModelContainer` schema in `DietLogApp.swift`

## 3. Seed loading

- [x] 3.1 Extend `DietLog/Services/SeedLoader.swift` with a `loadActivities()` method that decodes
  `activities_seed.json` into `[Activity]`
- [x] 3.2 Call `loadActivities()` at app launch (parallel to ingredient seeding) and expose the
  catalog to views via a shared source (env object, observable singleton, or similar — match the
  existing ingredient pattern)

## 4. Logging UI

- [x] 4.1 Add an `ActivityLoggingView` under `DietLog/Views/Logging/` with: searchable list of
  seeded activities, a "Custom" affordance, a minutes input, and Save/Cancel
- [x] 4.2 When "Custom" is chosen, reveal name + cal/hour fields inline on the same sheet
- [x] 4.3 Disable Save when minutes is `<= 0` or, for custom mode, when name is empty or cal/hour is
  `<= 0`
- [x] 4.4 On save, construct an `ActivityEntry` with snapshotted name/cal-hour and append it to the
  target `DayLog.activities`

## 5. Day view

- [x] 5.1 Add an "Activity" section to `DietLog/Views/Day/` rendering each entry's name, minutes,
  and computed `caloriesBurned`
- [x] 5.2 Add an editable steps row in the Activity section: numeric input for step count plus a
  label showing the computed `stepsCaloriesBurned`; reject negative values
- [x] 5.3 Show the day's `totalCaloriesBurned` (entries + steps) as a distinct value next to (not
  subtracted from) the existing intake total
- [x] 5.4 Support swipe-to-delete on each activity row — applies uniformly to entries originally
  logged as seeded or as custom — removing the entry from its `DayLog`
- [x] 5.5 Add an entry point (button or "+" affordance) on the day view that opens
  `ActivityLoggingView` for that day

## 6. Verification

- [x] 6.1 Build the app in Xcode and confirm no SwiftData schema warnings
- [ ] 6.2 Manually log one seeded activity and one custom activity; verify minutes, snapshots, and
  computed `caloriesBurned` (e.g., 30 min @ 600 cal/h → 300.0)
- [ ] 6.3 Enter a steps value (e.g., 10000) and verify `stepsCaloriesBurned` is 400.0 and is
  included in `totalCaloriesBurned`
- [ ] 6.4 Verify the day view shows intake and burned (entries + steps) as two separate totals (no
  subtraction)
- [ ] 6.5 Swipe-delete both a seeded-source and a custom-source activity entry; confirm the burned
  total updates correctly in each case
- [ ] 6.6 Delete a `DayLog` and confirm its `ActivityEntry` rows are also removed (cascade)
