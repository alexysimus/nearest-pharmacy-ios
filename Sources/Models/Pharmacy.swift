import CoreLocation
import Foundation

enum AppLocale: String, CaseIterable, Identifiable, Sendable {
    case fi
    case en
    case sv

    var id: String { rawValue }

    var shortLabel: String {
        rawValue.uppercased()
    }

    var numberLocaleIdentifier: String {
        switch self {
        case .en: return "en_GB"
        case .fi: return "fi_FI"
        case .sv: return "sv_FI"
        }
    }

    var accessibilityName: String {
        switch self {
        case .fi: return "Suomi"
        case .en: return "English"
        case .sv: return "Svenska"
        }
    }
}

enum PharmacyStatus: String, Sendable {
    case open
    case closed
    case unknown

    var copyKey: String {
        switch self {
        case .open: return "statusOpen"
        case .closed: return "statusClosed"
        case .unknown: return "statusUnknown"
        }
    }
}

struct Pharmacy: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    let address: String?
    let postcode: String?
    let city: String?
    let openingHours: String?
    let phone: String?
    let website: String?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var fullAddress: String {
        PharmacyRanking.formatFullAddress(self)
    }
}

struct RankedPharmacy: Identifiable, Hashable, Sendable {
    let pharmacy: Pharmacy
    let distanceKm: Double
    let status: PharmacyStatus

    var id: String { pharmacy.id }
}

struct Coordinates: Equatable, Sendable {
    let latitude: Double
    let longitude: Double

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct CityPreset: Identifiable, Equatable, Sendable {
    let id: String
    let names: [AppLocale: String]
    let latitude: Double
    let longitude: Double

    var coordinates: Coordinates {
        Coordinates(latitude: latitude, longitude: longitude)
    }

    func displayName(for locale: AppLocale) -> String {
        names[locale] ?? names[.en] ?? id
    }

    static let helsinkiCentral = CityPreset(
        id: "helsinki-central",
        names: [
            .en: "Helsinki Central",
            .fi: "Helsingin keskusta",
            .sv: "Helsingfors centrum",
        ],
        latitude: 60.1699,
        longitude: 24.9384
    )

    static let all: [CityPreset] = [
        helsinkiCentral,
        CityPreset(
            id: "espoo-tapiola",
            names: [
                .en: "Espoo, Tapiola",
                .fi: "Espoo, Tapiola",
                .sv: "Esbo, Hagalund",
            ],
            latitude: 60.1756,
            longitude: 24.8058
        ),
        CityPreset(
            id: "tampere",
            names: [
                .en: "Tampere",
                .fi: "Tampere",
                .sv: "Tammerfors",
            ],
            latitude: 61.4978,
            longitude: 23.761
        ),
        CityPreset(
            id: "turku",
            names: [
                .en: "Turku",
                .fi: "Turku",
                .sv: "Åbo",
            ],
            latitude: 60.4518,
            longitude: 22.2666
        ),
        CityPreset(
            id: "oulu",
            names: [
                .en: "Oulu",
                .fi: "Oulu",
                .sv: "Uleåborg",
            ],
            latitude: 65.0121,
            longitude: 25.4651
        ),
    ]
}

enum ActiveLocationSource: Equatable, Sendable {
    case defaultPreset
    case gps(Coordinates)
    case preset(CityPreset)
    case custom(Coordinates, String)
}
