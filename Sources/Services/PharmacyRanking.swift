import Foundation

enum PharmacyRanking {
    static let earthRadiusKm = 6371.0

    static let finlandMinLat = 59.0
    static let finlandMaxLat = 71.0
    static let finlandMinLon = 19.0
    static let finlandMaxLon = 32.0

    static func haversineKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let phi1 = lat1 * .pi / 180.0
        let phi2 = lat2 * .pi / 180.0
        let dPhi = (lat2 - lat1) * .pi / 180.0
        let dLambda = (lon2 - lon1) * .pi / 180.0

        let sinHalfPhi = sin(dPhi / 2.0)
        let sinHalfLambda = sin(dLambda / 2.0)
        let rawA = sinHalfPhi * sinHalfPhi + cos(phi1) * cos(phi2) * sinHalfLambda * sinHalfLambda
        let a = min(1.0, max(0.0, rawA))
        let c = 2.0 * atan2(sqrt(a), sqrt(1.0 - a))
        return earthRadiusKm * c
    }

    /// Deterministic sort: straight-line distance ascending, tie-broken by `(name.lowercased(), id)`.
    static func rankPharmacies(
        _ pharmacies: [Pharmacy],
        userLat: Double,
        userLon: Double,
        at instant: Date
    ) -> [RankedPharmacy] {
        let ranked = pharmacies.map { pharmacy in
            RankedPharmacy(
                pharmacy: pharmacy,
                distanceKm: haversineKm(
                    lat1: userLat,
                    lon1: userLon,
                    lat2: pharmacy.latitude,
                    lon2: pharmacy.longitude
                ),
                status: OpeningHoursEvaluator.status(openingHours: pharmacy.openingHours, at: instant)
            )
        }

        return ranked.sorted { lhs, rhs in
            if lhs.distanceKm != rhs.distanceKm {
                return lhs.distanceKm < rhs.distanceKm
            }
            let nameL = lhs.pharmacy.name.lowercased()
            let nameR = rhs.pharmacy.name.lowercased()
            if nameL != nameR {
                return nameL < nameR
            }
            return lhs.pharmacy.id < rhs.pharmacy.id
        }
    }

    static func formatDistance(_ distanceKm: Double, locale: AppLocale) -> String {
        if distanceKm < 1.0 {
            let meters = Int(((distanceKm * 1000.0) / 10.0).rounded()) * 10
            return "\(meters) m"
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: locale.numberLocaleIdentifier)
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 1
        let value = formatter.string(from: NSNumber(value: distanceKm)) ?? String(format: "%.1f", distanceKm)
        return "\(value) km"
    }

    static func parseCoordinateInput(_ raw: String) -> Double? {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty,
              normalized.range(of: "^-?\\d+(?:\\.\\d+)?$", options: .regularExpression) != nil
        else {
            return nil
        }
        return Double(normalized)
    }

    static func isValidFinlandCoords(latitude: Double, longitude: Double) -> Bool {
        latitude.isFinite &&
            longitude.isFinite &&
            latitude >= finlandMinLat &&
            latitude <= finlandMaxLat &&
            longitude >= finlandMinLon &&
            longitude <= finlandMaxLon
    }

    static func sanitizeExternalURL(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let host = url.host,
              !host.isEmpty
        else {
            return nil
        }
        return url
    }

    static func sanitizeTelURL(_ raw: String?) -> URL? {
        guard let raw else { return nil }
        let firstNumber = raw.split(separator: ";").first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? ""
        let allowed = CharacterSet(charactersIn: "0123456789+-() ")
        let cleaned = String(firstNumber.unicodeScalars.filter { allowed.contains($0) })
            .trimmingCharacters(in: .whitespaces)
        let digitCount = cleaned.filter(\.isNumber).count
        guard digitCount >= 3 else { return nil }
        let compact = cleaned.replacingOccurrences(of: " ", with: "")
        return URL(string: "tel:\(compact)")
    }

    static func formatFullAddress(_ pharmacy: Pharmacy) -> String {
        let cityPart = [pharmacy.postcode, pharmacy.city]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return [pharmacy.address, cityPart]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}
