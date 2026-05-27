## Why

There is no dedicated personal iOS app for logging daily meals with calorie tracking, a curated food database, and PDF reporting. This app fills that gap — a focused, offline-first tool for tracking what you eat each day, understanding your calorie intake, and exporting a summary for any time period.

## What Changes

- New standalone iOS application built with SwiftUI (iOS 18) targeting iPhone
- Calendar-based daily meal logging across four meal slots: Breakfast, Lunch, Dinner, Snacks
- Ingredient database seeded with ~200 common foods (USDA-sourced calorie data), user-extensible
- Meal template system: named combos of ingredients with quantities; calories auto-calculated
- Flexible logging: log via template or freeform (name + estimated calories)
- Quantity units: grams, millilitres, and portions (app defaults, user-overridable per ingredient)
- Daily calorie goal with progress indicator (default: 1500 cal/day, user-configurable)
- Favourites: mark meal templates for quick access
- PDF export for a selected date range — daily list, summary table, calorie chart
- Optional iCloud sync via CloudKit (SwiftData + CloudKit)

## Capabilities

### New Capabilities

- `ingredient-database`: Manage the library of food ingredients with calorie data and portion definitions
- `meal-templates`: Create and manage named meal combos composed of ingredients with quantities
- `meal-logging`: Log meals against calendar days across four meal slots
- `calorie-tracking`: Calculate and display daily calorie totals against a configurable goal
- `favourites`: Mark and quickly access frequently used meal templates
- `pdf-export`: Generate and share PDF reports for a selected date range

### Modified Capabilities

_(none — this is a greenfield app)_

## Impact

- New iOS application, no existing codebase affected
- Dependencies: SwiftUI, SwiftData, CloudKit (optional), Swift Charts, PDFKit — all Apple frameworks, no third-party packages
- USDA FoodData Central data bundled as a seed file (JSON/CSV) — no runtime API calls required
- Targets iOS 18+ / iPhone 16 Pro; no iPad or macOS support in scope
