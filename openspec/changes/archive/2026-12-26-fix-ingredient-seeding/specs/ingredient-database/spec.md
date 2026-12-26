## MODIFIED Requirements

### Requirement: Seeded ingredient database on first launch
The app SHALL bundle a valid JSON seed file containing at least 150 common food ingredients with calorie data. On first launch, the app SHALL load this seed data into the local database. Subsequent launches SHALL NOT re-seed unless the bundled seed version is higher than the stored one. Loading a new seed version SHALL insert only the ingredients whose name is not in the database yet, ignoring case, and SHALL NOT change existing ingredients.

#### Scenario: First launch seed loading
- **WHEN** the app launches for the first time (no stored seed version in UserDefaults)
- **THEN** all bundled ingredients are inserted into the database with `isSeeded: true` and the current seed version is stored

#### Scenario: Subsequent launch skips seeding
- **WHEN** the app launches and the stored seed version equals the bundled one
- **THEN** the seed loading step is skipped and the app proceeds normally

#### Scenario: New seed version adds only missing ingredients
- **WHEN** the app launches with a higher bundled seed version and "Feta Cheese" is already in the database
- **THEN** the missing ingredients are inserted, and "Feta Cheese" is neither duplicated nor changed
