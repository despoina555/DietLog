## Why

`ingredients_seed.json` was missing a comma, so the whole file failed to decode and a fresh install
started with an empty ingredient list. The seed version was also not raised when foods were added, so
existing installs would never have received them.

## What Changes

- Repair the seed file. It contains 157 ingredients.
- Raise the seed version to 2.
- When a new seed version is loaded, insert only the ingredients that are not in the database yet.
- Add automated tests for ingredient and activity seeding.

## Capabilities

### New Capabilities

_(none)_

### Modified Capabilities

- `ingredient-database`: defines what happens to existing ingredients when a new seed version is loaded.

## Impact

- `DietLog/Resources/ingredients_seed.json`, `DietLog/Services/SeedLoader.swift`
- New `DietLogTests` unit test target in `project.yml`
