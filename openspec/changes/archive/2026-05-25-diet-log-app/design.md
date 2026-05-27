## Context

Greenfield iOS application for personal meal logging and calorie tracking. No existing codebase. The app runs on a single user's iPhone 16 Pro (iOS 18), with optional iCloud sync via CloudKit. All data is stored locally using SwiftData; no custom backend is required. The user is the sole actor.

## Goals / Non-Goals

**Goals:**
- Offline-first, fully functional without internet
- Fast daily logging — minimal taps to record a meal
- Accurate calorie calculation from a curated ingredient database
- PDF reports exportable and shareable from the device
- Optional iCloud sync so data survives device restore/replacement

**Non-Goals:**
- Multi-user or social features
- Barcode scanning or live food-API lookup
- iPad or macOS support
- Macro tracking beyond calories (protein, fat, carbs) — v1 calories only
- Push notifications or reminders

## Decisions

### D1 — Persistence: SwiftData + CloudKit

**Decision**: Use SwiftData as the ORM with an optional CloudKit container for iCloud sync.

**Rationale**: SwiftData (iOS 17+) is Apple's modern replacement for Core Data, with a cleaner Swift API and first-class CloudKit integration. Since the app targets iOS 18 and only Apple frameworks, this avoids any third-party dependency. CloudKit sync can be toggled by whether the user is signed into iCloud — no extra code path needed.

**Alternatives considered**:
- SQLite + GRDB: More control, but no free iCloud sync and adds a dependency.
- Core Data: Mature but verbose; SwiftData is strictly better for new iOS 18 projects.

---

### D2 — Data Model

```
Ingredient
  id: UUID
  name: String
  caloriesPer100g: Double?      // for weight-based items
  caloriesPer100ml: Double?     // for volume-based items
  caloriesPerUnit: Double?      // for portion-based items
  defaultPortionLabel: String?  // e.g. "1 glass", "½ unit"
  defaultPortionAmount: Double? // amount in base unit (ml or g)
  unitType: UnitType            // .weight | .volume | .portion
  isSeeded: Bool                // true = from bundled DB, false = user-created

MealTemplate
  id: UUID
  name: String
  isFavourite: Bool
  components: [TemplateComponent]

TemplateComponent
  id: UUID
  ingredient: Ingredient
  quantity: Double
  unit: QuantityUnit            // .grams | .millilitres | .portions

DayLog
  id: UUID
  date: Date (day-granularity)
  entries: [MealEntry]

MealEntry
  id: UUID
  slot: MealSlot                // .breakfast | .lunch | .dinner | .snack
  kind: EntryKind               // .template(MealTemplate, quantity) | .freeform(name, calories)
  loggedAt: Date
```

Calorie calculation:
- Template entry: sum(ingredient.caloriesPerUnit(unitType) × quantity) for each component
- Freeform entry: user-supplied flat calorie value

---

### D3 — Seeded Ingredient Database

**Decision**: Bundle a curated JSON seed file (~200 items) derived from USDA FoodData Central, loaded once at first launch into SwiftData.

**Rationale**: Works fully offline, no API costs, predictable calorie data, fast search. 200 items covers the majority of everyday foods. Users can add custom ingredients for anything missing.

**Seed loading**: On first launch, check `UserDefaults` for `seedLoaded` flag. If false, read the bundled JSON, insert all ingredients with `isSeeded: true`, set flag. Subsequent launches skip this step.

---

### D4 — PDF Generation: PDFKit + Swift Charts snapshot

**Decision**: Generate PDFs using PDFKit, with chart pages created by rendering Swift Charts views to `UIImage` via `ImageRenderer`.

**Rationale**: PDFKit is Apple's native PDF framework; no third-party library needed. Swift Charts renders natively on-device. `ImageRenderer` (iOS 16+) captures any SwiftUI view as an image, which can be embedded in a PDF page.

**PDF structure**:
1. Cover: date range + total days logged
2. Daily pages: one section per day — meal slot list with items and calories
3. Summary table: date | total calories | vs goal (over/under)
4. Chart page: bar chart of daily calories over the range, goal line overlay

---

### D5 — iCloud Sync

**Decision**: Use SwiftData's built-in CloudKit integration (`ModelContainer` with `cloudKitDatabase: .automatic`). Make it opt-in based on iCloud availability.

**Rationale**: Zero extra sync code. SwiftData handles conflict resolution and incremental sync automatically. If the user is not signed into iCloud, the app falls back to local-only storage silently.

**Constraint**: CloudKit requires all model properties to be optional or have defaults — the data model is designed with this in mind.

---

### D6 — App Architecture

**Decision**: MVVM with SwiftUI's `@Observable` macro (iOS 17+).

- Views are SwiftUI views
- ViewModels use `@Observable` for reactive state
- SwiftData models accessed via `@Environment(\.modelContext)`
- No third-party architecture frameworks

---

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| SwiftData CloudKit sync conflicts (two devices editing same day) | Last-write-wins is SwiftData default; acceptable for single-user personal app |
| USDA seed data may have missing items for user's diet | User can create custom ingredients; seed is a starting point, not exhaustive |
| PDF chart image quality on high-DPI screen | Use `ImageRenderer` with `scale: UIScreen.main.scale` to ensure Retina resolution |
| Seeded DB update path (future app update with new foods) | `isSeeded` flag allows re-seeding on version bump via a `seedVersion` in UserDefaults |

## Open Questions

- **App name**: "Intake" or "Morsel" or other — to be decided before App Store submission (no code impact)
- **Daily calorie goal**: Default is 1500 cal/day, user-configurable in Settings — confirm whether goal is a single global value or per-day override
- **First launch experience**: Onboarding screen to explain the app, or go straight to today's log?
