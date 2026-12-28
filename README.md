# DietLog

A SwiftUI iOS app for logging daily meals, tracking calories, and exporting your food diary as a
PDF. Built with SwiftData + CloudKit so your data syncs across devices when signed in to iCloud.

## Features

- **Daily log** — Browse a calendar and record meals in four slots: Breakfast, Lunch, Dinner,
  Snacks.
- **Ingredient database** — Seeded library of ingredients (with calories per 100g / 100ml / portion)
  that you can extend with your own.
- **Meal templates** — Compose reusable meals from ingredients with quantities and units (g, ml,
  portions); calories are calculated automatically.
- **Favourites** — Star templates you use often for quick logging.
- **Calorie summary** — Per-slot and per-day totals; charts over time.
- **PDF export** — Generate a printable diary covering a date range.
- **iCloud sync** — SwiftData uses CloudKit when available, with a local-only fallback.

## Tech stack

- Swift 6 / SwiftUI
- SwiftData with CloudKit (`cloudKitDatabase: .automatic`)
- iOS 18.0+ deployment target
- Project generated via [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`project.yml`)
- Spec-driven workflow via [OpenSpec](./openspec/)

## Project layout

```
DietLog/
├── App/             # @main entry point, ModelContainer setup
├── Models/          # SwiftData @Model types (Ingredient, MealEntry, MealTemplate, DayLog, ...)
├── ViewModels/
├── Views/
│   ├── Calendar/    # Month view + day picker
│   ├── Day/         # Single-day detail
│   ├── Logging/     # Add / edit entry sheets
│   ├── Templates/   # Template list, form, component picker
│   ├── Ingredients/ # Ingredient list, detail, form
│   ├── Favourites/
│   ├── Calories/    # Daily summary widgets
│   ├── Export/      # PDF export + calorie chart
│   ├── Navigation/  # MainTabView
│   └── Settings/
├── Services/        # SeedLoader (initial ingredient import)
├── PDFExport/       # PDFGenerator
├── Resources/       # ingredients_seed.json
└── Info.plist
```

## Getting started

### Prerequisites

- Xcode 16+ (Swift 6 toolchain)
- macOS with iOS 18 SDK
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`
- An Apple Developer Team ID if you want to run on a physical device with CloudKit

### Build

```bash
# Regenerate the Xcode project from project.yml
xcodegen generate

# Open in Xcode
open DietLog.xcodeproj
```

Set your Apple Developer Team ID in `project.yml` (the `DEVELOPMENT_TEAM` setting) before building
to device.

## Data model

- `Ingredient` — name, unit type (weight / volume / portion), calories per base unit
- `TemplateComponent` — an ingredient + quantity + unit, belonging to a template
- `MealTemplate` — a named collection of components; can be marked favourite
- `MealEntry` — a logged item in a meal slot, with a calorie *snapshot* taken at log time
- `DayLog` — the day's entries, keyed to midnight UTC

Calories on `MealEntry` are snapshotted, so editing an ingredient later doesn't rewrite history.

## Working with OpenSpec

Feature changes follow a spec-driven flow under `openspec/`:

- `openspec/specs/` — current capability specs (calorie-tracking, favourites, ingredient-database,
  meal-logging, meal-templates, pdf-export)
- `openspec/changes/` — proposed and archived changes

Use the `/opsx` slash commands (`propose`, `explore`, `apply`, `archive`) to drive new work.

<img width="660" height="1434" alt="IMG_0484" src="https://github.com/user-attachments/assets/739c5ec7-4cdb-49f4-a430-7676cce331ec" />
<img width="660" height="1434" alt="IMG_0483" src="https://github.com/user-attachments/assets/cdd3626b-89bc-4251-a3a4-084e5682d8a6" />

