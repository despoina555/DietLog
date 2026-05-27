## ADDED Requirements

### Requirement: Date range selection for export
The user SHALL be able to select a start date and end date to define the range of days included in a PDF export.

#### Scenario: Selecting a valid date range
- **WHEN** the user selects a start date before or equal to the end date
- **THEN** the export can proceed for that range

#### Scenario: Invalid date range
- **WHEN** the user selects a start date after the end date
- **THEN** the app shows an error and prevents export until the range is corrected

---

### Requirement: PDF daily log section
The generated PDF SHALL include a section for each day in the selected range. Each day section SHALL list all meal entries grouped by slot (Breakfast, Lunch, Dinner, Snacks), showing the item name and its calorie value. Days with no entries SHALL be shown with a "No entries" note.

#### Scenario: Day with entries in PDF
- **WHEN** a day has logged entries
- **THEN** the PDF shows the date, each slot header, and each entry with its name and calories

#### Scenario: Empty day in PDF
- **WHEN** a day in the range has no logged entries
- **THEN** the PDF shows the date with a "No entries logged" note

---

### Requirement: PDF summary table
The generated PDF SHALL include a summary table listing each day in the range with its total calories logged and whether the daily goal was met (over or under, by how many calories).

#### Scenario: Summary table row
- **WHEN** a day has 1200 cal logged against a 1500 cal goal
- **THEN** the summary table row shows the date, 1200 cal, and "−300 cal" (under goal)

---

### Requirement: PDF calorie chart
The generated PDF SHALL include a bar chart showing daily calorie totals for each day in the selected range, with a horizontal line indicating the daily calorie goal.

#### Scenario: Chart with goal line
- **WHEN** the PDF is generated
- **THEN** the chart shows one bar per day and a horizontal line at the daily goal value

---

### Requirement: PDF share sheet
Once generated, the PDF SHALL be presented via the iOS share sheet, allowing the user to save it to Files, share via AirDrop, email, or any other installed share destination.

#### Scenario: Sharing the PDF
- **WHEN** the user taps "Export" after selecting a date range
- **THEN** the app generates the PDF and opens the iOS share sheet with the PDF attached
