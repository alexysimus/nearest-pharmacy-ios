# Architecture Decision Records (ADRs) - iOS

## ADR-001: Bundled Offline OSM Snapshot Instead of Live Overpass Queries
- **Context:** Finding a pharmacy should work reliably offline, without API keys, rate limits, or third-party outages.
- **Decision:** Generate `shared/data/pharmacies.json` once from OpenStreetMap Overpass (`amenity=pharmacy`, `ISO3166-1=FI`) and bundle the identical JSON file into both the iOS and Web repositories.
- **Rejected alternative:** Live Overpass API requests on app launch (adds latency, fails offline, and leaks user location bounding boxes).
- **Consequences:** Instant offline startup and zero network leakage of user coordinates. Trade-off: OSM coverage is community-maintained and may differ slightly from the official Fimea pharmacy register; the footer discloses this transparently.

## ADR-002: Unknown Hours Never Treated as Closed
- **Context:** Many OSM pharmacy records either omit `opening_hours` (142 of 765) or use edge-case syntax (33 of 623 tagged records, such as `SH`, seasonal ranges, or open-ended `08:00+`).
- **Decision:** Unsupported or missing `opening_hours` always return `unknown` (`nil`), never `closed`.
- **Rejected alternative:** Defaulting unparseable records to `closed` (misleads patients looking for open pharmacies).
- **Consequences:** Users are never told a pharmacy is closed merely because a parser lacks a rule.

## ADR-003: Explicit `Europe/Helsinki` Timezone Evaluation
- **Context:** Automated CI runners (GitHub Actions macOS/Linux) run in UTC, not Finnish local time, and users may travel across timezones.
- **Decision:** Every evaluator converts `Date` explicitly to `TimeZone(identifier: "Europe/Helsinki")!` using a Gregorian calendar before evaluating weekdays, overnight spills, and Finnish public holidays.
- **Rejected alternative:** Using `Calendar.current` / `TimeZone.current` (breaks deterministic results on UTC runners and travelling devices).
- **Consequences:** Identical results regardless of device or CI timezone.

## ADR-004: Including Midsummer Eve and Christmas Eve in `PH`
- **Context:** Formally Finland has 13 statutory public holidays; Midsummer Eve and Christmas Eve are de facto non-working days commonly grouped with `PH` in opening-hours data.
- **Decision:** Include both eves in `finnishPublicHolidays(year:)` and document this assumption explicitly here and in `shared/reference/opening_hours.py`.
- **Rejected alternative:** Excluding both eves from `PH` (incorrectly shows many Finnish pharmacies as open during holiday closures).
- **Consequences:** Matches how Finnish pharmacies typically apply `Su,PH` rules.

## ADR-005: On-Device Privacy & Native MapKit
- **Context:** Healthcare-adjacent utilities should minimize data exposure and avoid unnecessary third-party SDKs.
- **Decision:** User GPS coordinates remain strictly on-device in memory (`CoreLocation`). Use Apple's native `MapKit` with zero third-party map SDKs, zero trackers, and zero API keys. Opening external Apple Maps directions (`MKMapItem`) happens only on explicit user tap.
- **Rejected alternative:** Embedding a third-party map SDK with API keys or server-side routing endpoints.
- **Consequences:** Strongest native privacy posture, zero extra binary bloat, and native iOS feel.

## ADR-006: XcodeGen + GitHub Actions for iOS Verification
- **Context:** Primary development happens on Windows while the iOS target is native SwiftUI.
- **Decision:** Define the Xcode project declaratively in `project.yml` (XcodeGen), ignore generated `.xcodeproj` files, and verify compilation, `XCTest` contract parity, and Simulator screenshots on GitHub Actions (`macos-26-intel`, running macOS 26 / Xcode 26 to stay on the current Apple SDK while avoiding arm64 runner queue congestion).
- **Rejected alternative:** Committing a hand-edited `.xcodeproj/project.pbxproj` (brittle merge conflicts and hard to maintain outside Xcode).
- **Consequences:** Reproducible iOS builds with clean Git diffs.

## ADR-007: Lightweight Nordic Local Search Without Heavy Fuzzy Libraries
- **Context:** Searching 765 Finnish pharmacies should forgive missing diacritics (`toolo`), joined compound words (`yliopistonapteekki`), minor Finnish typos (`tolo`, `kampi`), and Swedish city names (`Helsingfors`), mirroring the sibling Web app.
- **Decision:** Implement deterministic, zero-dependency Swift matching the Web app: Unicode NFD diacritic folding, multi-token AND filtering, compact no-space matching, repeated-letter collapse + bounded Damerau-Levenshtein distance <= 1 for tokens >= 4 chars, and 6 FI/SV major-city aliases. Preserve distance-ascending order.
- **Rejected alternative:** Adding third-party fuzzy-search packages or sending search queries to a remote geocoder.
- **Consequences:** Identical search behavior across Web and iOS with zero external dependencies or network leaks.

## ADR-008: iPhone-Only Portrait Scope
- **Context:** The primary use case is checking the nearest open pharmacy quickly on a phone while out or immediately after receiving a prescription.
- **Decision:** Scope the app target to **iPhone portrait** (`TARGETED_DEVICE_FAMILY: "1"`, `UIInterfaceOrientationPortrait`).
- **Rejected alternative:** Maintaining separate iPad split-view and landscape layouts before shipping a reliable phone experience (adds layout complexity and screenshot matrices without serving the core patient moment).
- **Consequences:** Tighter, more polished one-handed map and bottom-sheet ergonomics with focused CI verification.
