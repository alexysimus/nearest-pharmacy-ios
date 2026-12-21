# Product Specification: Nearest Pharmacy (iOS SwiftUI)

Offline-first native SwiftUI app for finding the nearest pharmacy in Finland. Shares the exact dataset, opening-hours rules, fixtures, copy, and design tokens in `shared/` with the sibling Web app (`alexysimus/nearest-pharmacy-web`).

## 1. Screens & Layout

1. **Main Map + Bottom Sheet (Option B)**
   - Native SwiftUI `MapKit` map showing status-colored pharmacy pins and user location dot.
   - Bottom sheet (`Peek` / `Half` / `Full` detents) supporting both drag gestures and a **1-tap pill handle toggle**.
   - In-place `FI | EN | SV` toggle, location status bar (`Use my location`, `Change location`), search box, `Open now` toggle + result count, top 10 pharmacy rows + `Show more`.
2. **Manual Location Picker Sheet**
   - City presets:
     - Helsinki Central (`60.1699, 24.9384`)
     - Espoo Tapiola (`60.1756, 24.8058`)
     - Tampere (`61.4978, 23.7610`)
     - Turku (`60.4518, 22.2666`)
     - Oulu (`65.0121, 25.4651`)
   - Custom latitude/longitude input with basic validation.
3. **Pharmacy Detail Sheet**
   - Name, status badge, formatted distance, full address (`address`, `postcode`, `city`).
   - Raw OSM `opening_hours` string + note that evaluation uses `Europe/Helsinki` time.
   - Explicit actions: `Directions` (`MKMapItem` / `maps://`), `Call` (when phone present), `Website` (when website present).

## 2. Core States

- **Default / GPS Not Requested:** Falls back cleanly to Helsinki Central (`60.1699, 24.9384`) with a clear banner and 1-tap `Use my location`.
- **GPS Granted:** Coordinates stored in memory only (`CoreLocation`).
- **GPS Denied / Unavailable:** Graceful fallback banner + manual picker sheet.
- **Empty (`Open now` or Search):** Explains next action with a 1-tap `Show all` CTA.
- **Missing / Unsupported Hours:** Always rendered as `Hours unknown` (amber badge) — never `Closed`.

## 3. Shared Data, Ranking & Nordic Search Contract

- **Data source:** Bundled `shared/data/pharmacies.json` (765 Finnish pharmacies from OSM Overpass API).
- **Time zone:** Explicit `TimeZone(identifier: "Europe/Helsinki")!`.
- **Distance:** Great-circle Haversine distance (`R = 6371.0 km`).
- **Sorting:** Distance ascending; deterministic tie-break by `(name.casefold(), id)`.
- **Formatting:** Under 1 km rounded to nearest 10 m (`350 m`); 1 km and above with 1 decimal using app-selected locale (`1.9 km` EN, `1,9 km` FI/SV).
- **Nordic Local Search:** Mirrors Web exactly — diacritic folding, multi-token AND, compact no-space match, Finnish double-letter collapse + Damerau-Levenshtein distance <= 1 for tokens >= 4 chars, and 6 FI/SV major-city aliases.
