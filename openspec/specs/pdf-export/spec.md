## Purpose

Export the food diary for a chosen period as a PDF and share it from the device.

## Requirements

### Requirement: Date range selection for export
The user SHALL be able to select a start date and end date to define the range of days included in a PDF export.

#### Scenario: Selecting a valid date range
- **WHEN** the user selects a start date before or equal to the end date
- **THEN** the export can proceed for that range

#### Scenario: Invalid date range
- **WHEN** the user selects a start date after the end date
- **THEN** the app shows an error and prevents export until the range is corrected

---

### Requirement: PDF calorie chart
The generated PDF SHALL include a bar chart showing daily calorie totals for each logged day in the selected range, with a horizontal line indicating the daily calorie goal.

#### Scenario: Chart with goal line
- **WHEN** the PDF is generated for a range with logged days
- **THEN** the chart shows one bar per logged day and a horizontal line at the daily goal value

### Requirement: PDF share sheet
Once generated, the PDF SHALL be presented via the iOS share sheet, allowing the user to save it to Files, share via AirDrop, email, or any other installed share destination. The file SHALL remain available until the next export. If the PDF cannot be saved, the app SHALL show an error message.

#### Scenario: Sharing the PDF
- **WHEN** the user taps "Export PDF" after selecting a date range
- **THEN** the app generates the PDF and opens the iOS share sheet with the PDF attached

#### Scenario: Export fails
- **WHEN** the PDF cannot be saved
- **THEN** the app shows an error message and does not open the share sheet

### Requirement: PDF daily table
The generated PDF SHALL contain a table with one row per logged day, in date order, and the columns Date, Meals, Total consumed and Total burned. The Meals column SHALL list the day's entries grouped by slot, each with its calories. Total burned SHALL include activities and steps. A day is logged when it has at least one meal entry, activity or step count. Days that are not logged SHALL be left out.

#### Scenario: Logged day in the table
- **WHEN** a day has meals and activities logged
- **THEN** its row shows the date, the meals grouped by slot, the total calories consumed and the total calories burned

#### Scenario: Day with nothing logged
- **WHEN** a day in the range has no meals, activities or steps
- **THEN** the table has no row for that day

#### Scenario: Table longer than one page
- **WHEN** the rows do not fit on one page
- **THEN** the table continues on the next page with the column headers repeated

#### Scenario: Nothing logged in the period
- **WHEN** no day in the selected range is logged
- **THEN** the PDF shows "No entries logged in this period."
