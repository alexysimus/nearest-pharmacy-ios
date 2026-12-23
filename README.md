# Nearest Pharmacy (Finland) - iOS App (SwiftUI)

You just received a prescription and need to know which pharmacy near you is open right now, especially in the evening, on a weekend, or on a public holiday. In Finland, electronic prescriptions go to the national Prescription Centre (*Reseptikeskus*) and can be dispensed at any pharmacy, so finding an open one nearby is the final step after a consultation (this is an independent utility with no affiliation to any healthcare provider).

<p align="center">
  <img src="docs/screenshots/screenshot-map.png" alt="Map with pharmacy pins and bottom sheet (English)" width="320" />
  <img src="docs/screenshots/screenshot-detail.png" alt="Pharmacy detail sheet with opening hours (Finnish)" width="320" />
</p>

Sibling Web app sharing the exact same `shared/` contract:
**[alexysimus/nearest-pharmacy-web](https://github.com/alexysimus/nearest-pharmacy-web)**

## Privacy Posture

- **On-device location only:** Coordinates come from `CoreLocation` only after you tap `Use location` or `Locate me`. Location stays strictly in memory on your device and is never sent to any server or written to logs.
- **No account, no trackers, no cookies:** Zero analytics SDKs, zero third-party map SDKs, and zero API keys.
- **Offline-first dataset:** All 765 pharmacies ship inside the app bundle. Opening hours, distance sorting, and search work offline.
- **Explicit external handoff:** Apple Maps directions (`MKMapItem`), phone calls (`tel:`), and pharmacy websites open only when you tap them.

## Build & Verification (macOS CI via XcodeGen)

The Xcode project is defined declaratively in `project.yml` so generated `.xcodeproj` files are never hand-edited or committed. Every push to `main` and `feat/**` runs `.github/workflows/ci.yml`:

1. Shared Python reference tests (`python -m unittest discover -s shared/reference -v`).
2. `xcodegen generate` on `macos-26-intel` (macOS 26 / Xcode 26; Intel runner pool chosen to avoid arm64 queue saturation, zero impact on local Apple Silicon builds).
3. `xcodebuild test` running `XCTest` parity against `shared/fixtures/contract_fixtures.json`, Nordic search rules, opening-hours formatting, and 3-locale copy parity.
4. iPhone Simulator launch capturing `screenshot-map.png` (EN map and half sheet) and `screenshot-detail.png` (FI detail sheet with formatted hours), uploaded with `TestResults.xcresult` as the `ios-results` artifact.

No Mac? Every push builds and tests on macOS CI, and the `ios-results` artifact contains the simulator screenshots and `TestResults.xcresult`.

To build locally on macOS with Xcode 15+ and XcodeGen:

```bash
brew install xcodegen
xcodegen generate
open NearestPharmacy.xcodeproj
```

## Architecture

- **`Sources/Models/`** - Core value types (`Pharmacy`, `RankedPharmacy`, `AppLocale`, `CityPreset`, `ActiveLocationSource`).
- **`Sources/Services/`** - `OpeningHoursEvaluator` (`Europe/Helsinki` + Finnish public holidays + render-time localization), `PharmacyRanking` (Haversine + URL/phone/coordinate validation), `NordicSearch` (diacritic folding, compact match, typo tolerance, FI/SV aliases), `CopyStore`, and on-demand `LocationService`.
- **`Sources/Theme/`** - `DesignTokens` mapped directly from `shared/tokens/design_tokens.json`.
- **`Sources/Views/`** - Native SwiftUI `MapKit` map with persistent bottom sheet, `PharmacyDetailSheet`, `LocationPickerSheet`, and `StatusBadgeView`.
- **`Tests/NearestPharmacyTests.swift`** - `XCTest` suite verifying all 24 opening-hours cases, 3 distance cases, 1 tie-breaking ranking case, bundled data load, Nordic search, localized formatting, and 3-locale copy hygiene.
- **`shared/`** - Single source of truth mirrored across Web and iOS: dataset (`pharmacies.json`), reference Python evaluators, `contract_fixtures.json`, `en/fi/sv` copy, and `design_tokens.json`.
- **`docs/`** - Product specification ([spec.md](docs/spec.md)) and Architecture Decision Records ([decisions.md](docs/decisions.md)).

## Languages

UI copy, city presets, distance formatting (`1.9 km` EN vs `1,9 km` FI/SV), and opening hours are localized across **English, Finnish, and Swedish** (Swedish is a national language of Finland).

## Data Provenance & Honest Limits

- **Source & date:** Snapshot of **765 Finnish pharmacies** generated on **2026-12-21** from the OpenStreetMap Overpass API (`amenity=pharmacy`, `ISO3166-1=FI`). Data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL).
- **Opening-hours coverage:** **623 of 765** records include an `opening_hours` tag (**142 missing**, 18.6%). Of those 623 tags, **590 parse cleanly (94.7%)**; **33** use unsupported syntax (such as seasonal or school-holiday rules) and are always shown as `Hours unknown` rather than `Closed`.
- **Opening hours can be wrong:** Community-maintained OpenStreetMap data may differ from the official Fimea pharmacy register and does not reflect sudden closures or holiday changes. Verify before travelling far.
- **What this app does not do:** No medical advice, no prescription lookup, and no medicine stock information.
- **Device scope:** Scoped to **iPhone portrait** (`TARGETED_DEVICE_FAMILY: "1"`). See [ADR-008](docs/decisions.md) for the rationale.
