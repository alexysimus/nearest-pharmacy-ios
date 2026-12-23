# Product Specification: Nearest Pharmacy (iOS SwiftUI)

Offline-first native SwiftUI app (iPhone portrait) for finding the nearest pharmacy in Finland. Shares the exact dataset, opening-hours rules, fixtures, copy, and design tokens in `shared/` with the sibling Web app (`alexysimus/nearest-pharmacy-web`).

## 1. Screens & Layout

1. **Main Map + Persistent Bottom Sheet**
   - Native SwiftUI `MapKit` map showing status-colored pharmacy pins (open / unknown / closed) and user location dot when granted.
   - Persistent bottom sheet (`Collapsed 88pt` / `Half 46%` / `Expanded 84%` detents) supporting both drag gestures and a **1-tap handle toggle**, keeping the map interactive behind the sheet up through half height.
   - In-place `FI | EN | SV` pill switcher, location status banner (`Use location`, `Change location`), search bar, `Open now` filter chip + result count, top 10 pharmacy cards + `Show more`.
   - Tapping a map pin highlights it, pans the camera cleanly above the sheet, and opens `PharmacyDetailSheet` directly.
2. **Manual Location Picker Sheet**
   - Localized city presets (`EN` / `FI` / `SV`):
     - Helsinki Central (`60.1699, 24.9384`)
     - Espoo, Tapiola (`60.1756, 24.8058`)
     - Tampere (`61.4978, 23.7610`)
     - Turku (`60.4518, 22.2666`)
     - Oulu (`65.0121, 25.4651`)
   - Custom latitude/longitude input supporting both dot and comma decimals with Finland bounding-box validation (`59-71 N`, `19-32 E`).
3. **Pharmacy Detail Sheet**
   - Name, status badge, formatted distance, full address (`address`, `postcode`, `city`).
   - Multiline localized opening hours rendered from canonical OSM `opening_hours` strings (preserving quoted comments verbatim), plus note that evaluation uses `Europe/Helsinki` time.
   - Explicit actions: `Directions` (`MKMapItem`), `Call` (when valid phone present), and `Website` (when valid `http`/`https` URL present).

## 2. Core States

- **Default / GPS Not Requested:** Falls back cleanly to Helsinki Central (`60.1699, 24.9384`) with a clear banner and 1-tap `Use location`.
- **GPS Granted:** Coordinates stored in memory only (`CoreLocation`).
- **GPS Denied / Unavailable:** Graceful fallback banner + manual picker sheet.
- **Empty (`Open now` or Search):** Explains next action with a 1-tap `Show all` or `Clear search` CTA.
- **Missing / Unsupported Hours:** Always rendered as `Hours unknown` (amber badge) - never `Closed`.

## 3. Shared Data, Ranking & Nordic Search Contract

- **Data source:** Bundled `shared/data/pharmacies.json` (765 Finnish pharmacies from OSM Overpass API, snapshot `2026-12-21`).
- **Time zone:** Explicit `TimeZone(identifier: "Europe/Helsinki")!`.
- **Distance:** Great-circle Haversine distance (`R = 6371.0 km`).
- **Sorting:** Distance ascending; deterministic tie-break by `(name.lowercased(), id)`.
- **Formatting:** Under 1 km rounded to nearest 10 m (`350 m`); 1 km and above with 1 decimal using app-selected locale (`1.9 km` EN, `1,9 km` FI/SV).
- **Nordic Local Search:** Mirrors Web exactly - diacritic folding, multi-token AND, compact no-space match, Finnish double-letter collapse + Damerau-Levenshtein distance <= 1 for tokens >= 4 chars, and 6 FI/SV major-city aliases.
