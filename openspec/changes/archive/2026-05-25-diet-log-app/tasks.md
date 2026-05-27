## 1. Project Setup

- [x] 1.1 Create new Xcode project (iOS App, SwiftUI, SwiftData, targeting iOS 18)
- [x] 1.2 Configure CloudKit capability and iCloud entitlement in Xcode
- [x] 1.3 Set up app bundle identifier and app name placeholder
- [x] 1.4 Create folder structure: Models/, Views/, ViewModels/, Resources/, PDFExport/

## 2. Data Models

- [x] 2.1 Define `UnitType` enum (.weight, .volume, .portion)
- [x] 2.2 Define `MealSlot` enum (.breakfast, .lunch, .dinner, .snack)
- [x] 2.3 Define `QuantityUnit` enum (.grams, .millilitres, .portions)
- [x] 2.4 Implement `Ingredient` SwiftData model with all fields (name, calorie refs, unit type, portion label/amount, isSeeded)
- [x] 2.5 Implement `TemplateComponent` SwiftData model (ingredient, quantity, unit)
- [x] 2.6 Implement `MealTemplate` SwiftData model (name, isFavourite, components)
- [x] 2.7 Implement `EntryKind` enum/type (.template, .freeform) with associated calorie value
- [x] 2.8 Implement `MealEntry` SwiftData model (slot, kind, loggedAt, calories snapshot)
- [x] 2.9 Implement `DayLog` SwiftData model (date, entries)
- [x] 2.10 Configure `ModelContainer` with CloudKit integration (`.automatic` with fallback to local)

## 3. Seed Database

- [x] 3.1 Prepare seed JSON file with ~200 USDA-sourced ingredients (name, unit type, calorie reference, common portion defaults)
- [x] 3.2 Add seed JSON to app bundle (Resources/)
- [x] 3.3 Implement `SeedLoader` service that reads the JSON and inserts ingredients with `isSeeded: true`
- [x] 3.4 Add `seedLoaded` / `seedVersion` flags to UserDefaults and call SeedLoader on first launch only

## 4. Ingredient Database

- [x] 4.1 Build `IngredientListView` — searchable list of all ingredients, grouped or sorted alphabetically
- [x] 4.2 Build `IngredientDetailView` — shows ingredient fields, edit button for custom ingredients
- [x] 4.3 Build `IngredientFormView` — create/edit form (name, unit type, calorie value, optional portion label and amount)
- [x] 4.4 Implement search filtering (case-insensitive, partial match on name)
- [x] 4.5 Enforce no-delete rule for seeded ingredients (hide delete action when `isSeeded: true`)
- [x] 4.6 Allow override of `defaultPortionAmount` for seeded ingredients

## 5. Meal Templates

- [x] 5.1 Build `TemplateListView` — searchable list of all templates with calorie totals
- [x] 5.2 Build `TemplateDetailView` — shows template components, total calories, favourite toggle
- [x] 5.3 Build `TemplateFormView` — create/edit form (name, add/remove/edit components)
- [x] 5.4 Build `ComponentPickerView` — ingredient picker with quantity input and unit selector
- [x] 5.5 Implement real-time calorie calculation as components are added/edited
- [x] 5.6 Enforce unique template name validation
- [x] 5.7 Implement delete template (does not affect past log entries)

## 6. Meal Logging

- [x] 6.1 Build `CalendarView` — monthly calendar with dots/calorie labels on logged days
- [x] 6.2 Build `DayView` — four slot sections (Breakfast, Lunch, Dinner, Snacks) with per-slot calorie subtotals
- [x] 6.3 Build `AddEntrySheetView` — bottom sheet with Favourites + full template list + freeform option
- [x] 6.4 Implement "log from template" flow (template picker → confirm → save MealEntry)
- [x] 6.5 Implement "log freeform" flow (name + calorie input → save MealEntry)
- [x] 6.6 Implement edit entry (template swap or freeform value change)
- [x] 6.7 Implement delete entry with swipe gesture
- [x] 6.8 Add "Today" toolbar button that scrolls calendar to today and opens today's DayView

## 7. Calorie Tracking

- [x] 7.1 Implement `DailyCalorieSummaryView` component — shows "X / Goal cal" with a progress bar
- [x] 7.2 Handle over-goal state with distinct colour treatment (e.g. red progress bar)
- [x] 7.3 Persist daily calorie goal in UserDefaults (default: 1500)
- [x] 7.4 Build `SettingsView` with calorie goal field (numeric input, saved on change)
- [x] 7.5 Display per-slot calorie subtotals in DayView slot headers

## 8. Favourites

- [x] 8.1 Implement favourite toggle on `TemplateDetailView` and `TemplateListView` (star icon)
- [x] 8.2 Build `FavouritesView` — lists all templates where `isFavourite == true` with calorie totals
- [x] 8.3 Add Favourites section to `AddEntrySheetView` at the top of the template picker
- [x] 8.4 Hide Favourites section in picker when no templates are marked as favourite

## 9. PDF Export

- [x] 9.1 Build `ExportView` — date range picker (start/end date) with export button
- [x] 9.2 Validate date range (start ≤ end), show inline error if invalid
- [x] 9.3 Implement `PDFGenerator` service using PDFKit
- [x] 9.4 Implement PDF cover page (date range, total days, app name)
- [x] 9.5 Implement PDF daily log pages (one section per day, grouped by slot, item + calories)
- [x] 9.6 Implement PDF summary table page (date | total cal | vs goal)
- [x] 9.7 Build calorie bar chart using Swift Charts (`BarMark` per day, `RuleMark` for goal line)
- [x] 9.8 Render Swift Charts view to `UIImage` using `ImageRenderer` at screen scale
- [x] 9.9 Embed chart image as a PDF page
- [x] 9.10 Present generated PDF via `UIActivityViewController` (iOS share sheet)

## 10. Navigation & Polish

- [x] 10.1 Set up tab bar navigation: Log (calendar), Templates, Favourites, Export, Settings
- [ ] 10.2 Add app icon (placeholder or final design)
- [ ] 10.3 Confirm app name and update bundle display name
- [ ] 10.4 Test iCloud sync on two devices (or simulator + device)
- [ ] 10.5 Test offline behaviour (no iCloud signed in — local-only fallback)
