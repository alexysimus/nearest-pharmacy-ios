# Engineering Rules (`nearest-pharmacy-ios`)

Self-contained product and engineering guardrails for both human contributors and AI coding agents working in this repository.

## 1. Healthcare-Grade Privacy
- **On-device coordinates only:** User latitude and longitude stay strictly on the device in memory (`CoreLocation`). Never transmit coordinates to any search or routing API, never log coordinates, and never place coordinates in URLs.
- **Native MapKit:** Use Apple's native `MapKit` (`Map` in SwiftUI) with zero third-party map SDKs and zero API keys.
- **Zero trackers, zero cookies:** No third-party analytics or ad SDKs.
- **Explicit external handoff:** Open Apple Maps (`MKMapItem`) directions, phone links (`tel:`), and pharmacy websites only on an explicit user tap.

## 2. Official Finnish & Swedish Terminology (`EN` / `FI` / `SV`)
- **English first:** `shared/copy/en.json` is the canonical source of truth. Finalize keys and copy in English before updating translations.
- **Official domain wording:** Transcreate `fi.json` and `sv.json` for native naturalness using official Finnish public sources (**Fimea, Apteekkariliitto / apteekki.fi, Kanta, Suomi.fi**), never literal word-for-word translation.
- **In-place language switch:** Support `FI | EN | SV` in place without losing active search, filter, or location state. Update locale number formatting (`1.9 km` EN vs `1,9 km` FI/SV) and render-time opening-hours formatting. Persist language choice locally only (`@AppStorage`).
- **Key parity & UI copy discipline:** Automated `XCTest` enforces 100% key parity across `en.json`, `fi.json`, and `sv.json`, non-empty values, and zero em-dashes (`—`). Use spaced hyphens (` - `) if needed. Keep controls concise (1-3 words) with 30-40% expansion headroom and no fixed text widths.

## 3. Shared Contract & XcodeGen Discipline
- `shared/fixtures/contract_fixtures.json` is the single contract verified by Python (`unittest`), iOS (`XCTest`), and the sibling Web repository (`Vitest`).
- Always evaluate `opening_hours` in explicit **`TimeZone(identifier: "Europe/Helsinki")!`** (never assume the device or CI runner clock is Finnish time).
- Missing or unsupported OpenStreetMap `opening_hours` syntax always yields `unknown` (`nil`), never `closed`.
- Ranking order is deterministic: straight-line Haversine distance ascending, tie-broken by `(name.lowercased(), id)`.
- Keep local search lightweight and dependency-free, matching the Web app: Unicode NFD diacritic folding, multi-token AND, compact no-space match, Finnish double-letter/1-typo tolerance, and FI/SV major-city aliases.
- Keep Xcode configuration in `project.yml` (XcodeGen). Never edit generated `.xcodeproj` files by hand and never commit them.

## 4. Accessibility, New-User-First UX & Repo Hygiene
- Never block launch behind mandatory location permission prompts. Default cleanly to Helsinki Central (`60.1699, 24.9384`) with a clear banner, 1-tap `Use location`, and a manual city/coordinate picker sheet.
- Support both drag gestures and a 1-tap handle toggle on the persistent bottom sheet.
- Self-explaining empty states with a clear next action (e.g., turning off `Open now` or clearing search).
- Maintain >= 44pt touch targets, VoiceOver labels, and Dynamic Type scaling.
- Scoped to iPhone portrait (`TARGETED_DEVICE_FAMILY: "1"`). Keep `.gitignore`, comments, and docstrings strictly project-generic, and treat `shared/tokens/design_tokens.json` as the single source of truth for colors, typography, and spacing.
