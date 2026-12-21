# Architecture Decision Records (ADRs) - iOS

## ADR-001: Bundled Offline OSM Snapshot Instead of Live Overpass Queries
- **Context:** Finding a pharmacy should work reliably offline, without API keys, rate limits, or third-party outages.
- **Decision:** Generate `shared/data/pharmacies.json` once from OpenStreetMap Overpass (`amenity=pharmacy`, Finland) and bundle the identical JSON file into both the iOS and Web repositories.
- **Consequences:** Instant offline startup and zero network leakage of user coordinates to search APIs. Trade-off: OSM coverage is community-maintained and may differ slightly from the official Fimea pharmacy register; the footer discloses this transparently.

## ADR-002: Unknown Hours Never Treated as Closed
- **Context:** Many OSM pharmacy records either omit `opening_hours` or use edge-case syntax (`SH`, seasonal ranges, open-ended `08:00+`).
- **Decision:** Unsupported or missing `opening_hours` always return `unknown` (`nil`), never `closed`.
- **Consequences:** Users are never misled into thinking a real pharmacy is closed just because a parser lacks a rule.

## ADR-003: Explicit `Europe/Helsinki` Timezone Evaluation
- **Context:** Automated CI runners (GitHub Actions macOS/Linux) run in UTC, not Finnish local time.
- **Decision:** Every evaluator converts `Date` explicitly to `TimeZone(identifier: "Europe/Helsinki")!` before evaluating weekdays, overnight spills, and Finnish public holidays.
- **Consequences:** Deterministic results regardless of device or runner timezone.

## ADR-004: Including Midsummer Eve and Christmas Eve in `PH`
- **Context:** Formally Finland has 13 statutory public holidays; Midsummer Eve and Christmas Eve are de facto non-working days commonly grouped with `PH` in opening-hours data.
- **Decision:** Include both eves in `finnish_public_holidays()` and document this assumption explicitly here and in `shared/reference/opening_hours.py`.
- **Consequences:** Matches how Finnish pharmacies typically apply `Su,PH` rules.

## ADR-005: On-Device Privacy & Native MapKit
- **Context:** Healthcare-adjacent utilities should minimize data exposure and avoid unnecessary third-party SDKs.
- **Decision:** User GPS coordinates remain strictly on-device in memory (`CoreLocation`). Use Apple's native `MapKit` with zero third-party map SDKs, zero trackers, and zero API keys. Opening external Apple Maps directions (`maps://`) happens only on explicit user tap.
- **Consequences:** Strongest native privacy posture, zero extra binary bloat, and native iOS feel.

## ADR-006: XcodeGen + GitHub Actions for iOS Verification
- **Context:** Primary development happens on Windows while the iOS target is native SwiftUI.
- **Decision:** Define the Xcode project declaratively in `project.yml` (XcodeGen), ignore generated `.xcodeproj` files, and verify compilation, `XCTest` contract parity, and Simulator screenshots on GitHub Actions (`macos-26`).
- **Consequences:** Reproducible iOS builds with zero hand-edited `.pbxproj` conflicts.

## ADR-007: Lightweight Nordic Local Search Without Heavy Fuzzy Libraries
- **Context:** Searching 765 Finnish pharmacies should forgive missing diacritics (`toolo`), joined compound words (`yliopistonapteekki`), minor Finnish typos (`tolo`, `kampi`), and Swedish city names (`Helsingfors`), mirroring the sibling Web app.
- **Decision:** Implement ~45 lines of deterministic, zero-dependency Swift matching the Web app: Unicode NFD diacritic folding, multi-token AND filtering, compact no-space matching, repeated-letter collapse + bounded Damerau-Levenshtein distance <= 1 for tokens >= 4 chars, and 6 FI/SV major-city aliases. Preserve distance-ascending order.
- **Consequences:** Identical search behavior across Web and iOS with zero external dependencies.
