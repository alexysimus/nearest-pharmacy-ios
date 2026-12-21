# Nearest Pharmacy (Finland) - iOS App (SwiftUI)

Offline-first native SwiftUI app that finds the nearest pharmacy in Finland, sorted by distance with accurate `Europe/Helsinki` opening-hours evaluation, native `MapKit` map, and GitHub Actions macOS CI verification.

Sibling Web app (React + TypeScript sharing the exact same `shared/` contract):
**[alexysimus/nearest-pharmacy-web](https://github.com/alexysimus/nearest-pharmacy-web)**

## Build & Verification (macOS CI via XcodeGen)

The Xcode project is defined declaratively in `project.yml` (never hand-edited `.xcodeproj` files). GitHub Actions (`.github/workflows/ci.yml`) runs on every push to `main` and `feat/**`:

1. Shared Python contract tests (`python -m unittest discover -s shared/reference -v`).
2. `xcodegen generate` on `macos-26`.
3. `xcodebuild test` (`XCTest` parity against `shared/fixtures/contract_fixtures.json`).
4. Simulator launch and screenshot capture (`screenshot.png` + `TestResults.xcresult` uploaded as the `ios-results` artifact).

## Architecture

- **`Sources/`** — SwiftUI views (`Map` + expandable sheet, detail sheet, manual location picker), `CoreLocation` manager, `Europe/Helsinki` opening-hours evaluator, Haversine ranking, and Nordic search (Phase 3).
- **`Tests/`** — `XCTest` suite verifying `contract_fixtures.json`, Nordic search rules, and 3-locale key parity.
- **`shared/data/pharmacies.json`** — Offline snapshot of **765 Finnish pharmacies** generated once from OpenStreetMap Overpass API (`amenity=pharmacy`, `ISO366-1=FI`).
- **`shared/fixtures/contract_fixtures.json`** — Cross-platform test vectors verified by Python (`unittest`), iOS (`XCTest`), and Web (`Vitest`).
- **`shared/copy/{en,fi,sv}.json`** — English canonical strings + Finnish and Finland-Swedish translations with automated key-parity tests.
- **`shared/tokens/design_tokens.json`** — Single source of truth for the calm Nordic medical palette shared across iOS and Web.
- **`docs/`** — Product specification ([spec.md](docs/spec.md)) and Architecture Decision Records ([decisions.md](docs/decisions.md)).

## Data Attribution & Coverage

Data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, licensed under ODbL. Community-maintained OSM coverage may differ slightly from the official Fimea pharmacy register; both apps note this in the footer.
