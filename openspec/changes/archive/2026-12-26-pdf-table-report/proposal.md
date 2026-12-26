## Why

The PDF used one page per day, including days with nothing logged, which made it long and hard to read.
Exporting was also unreliable: the file was deleted as soon as the share sheet closed, and errors were
hidden from the user.

## What Changes

- Replace the cover, the daily pages and the summary table with one table: date, meals, total consumed
  and total burned.
- Leave out days with nothing logged. A day counts as logged when it has a meal, an activity or steps.
- Show only logged days in the chart. The goal line stays.
- Keep the exported file until the next export, and show a message when the export fails.

## Capabilities

### New Capabilities

_(none)_

### Modified Capabilities

- `pdf-export`: new table layout, empty days left out, export errors shown.

## Impact

- `DietLog/PDFExport/PDFGenerator.swift`, `DietLog/Views/Export/ExportView.swift`
- `DietLog/Models/DayLog.swift` gains `isLogged`
- The per-day comparison with the goal is no longer in the PDF as text, only as the line in the chart.
