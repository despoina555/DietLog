## 1. Fix

- [x] 1.1 Add the missing comma to `ingredients_seed.json`
- [x] 1.2 Raise `currentSeedVersion` to 2
- [x] 1.3 Skip ingredients whose name already exists, ignoring case

## 2. Verification

- [x] 2.1 Add `SeedLoaderTests` and the `DietLogTests` target
- [ ] 2.2 Run the tests in Xcode
- [ ] 2.3 On a phone with the old version, confirm that "Tzatziki" appears and that no food is duplicated
