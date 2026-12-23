import XCTest
@testable import NearestPharmacy

final class NearestPharmacyTests: XCTestCase {
    private struct ContractFixtures: Decodable {
        let openingHoursCases: [OpeningHoursCase]
        let distanceCases: [DistanceCase]
        let rankingCase: RankingCase
    }

    private struct OpeningHoursCase: Decodable {
        let id: String
        let openingHours: String?
        let instantUtc: String
        let expected: Bool?
        let note: String
    }

    private struct DistanceCase: Decodable {
        let id: String
        let lat1: Double
        let lon1: Double
        let lat2: Double
        let lon2: Double
        let expectedKm: Double
        let toleranceKm: Double
    }

    private struct RankingCase: Decodable {
        let userLat: Double
        let userLon: Double
        let pharmacies: [FixturePharmacy]
        let expectedOrder: [String]
    }

    private struct FixturePharmacy: Decodable {
        let id: String
        let name: String
        let latitude: Double
        let longitude: Double
    }

    private func loadFixtures() throws -> ContractFixtures {
        let bundle = Bundle(for: Self.self)
        let url = try XCTUnwrap(
            bundle.url(forResource: "contract_fixtures", withExtension: "json"),
            "Missing contract_fixtures.json in test bundle"
        )
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ContractFixtures.self, from: data)
    }

    private func parseISO8601(_ value: String) throws -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return try XCTUnwrap(formatter.date(from: value), "Invalid ISO8601 date: \(value)")
    }

    func testOpeningHoursContractCases() throws {
        let fixtures = try loadFixtures()
        XCTAssertEqual(fixtures.openingHoursCases.count, 24)
        for testCase in fixtures.openingHoursCases {
            let instant = try parseISO8601(testCase.instantUtc)
            let actual = OpeningHoursEvaluator.isOpen(openingHours: testCase.openingHours, at: instant)
            XCTAssertEqual(actual, testCase.expected, "\(testCase.id): \(testCase.note)")
        }
    }

    func testDistanceContractCases() throws {
        let fixtures = try loadFixtures()
        XCTAssertEqual(fixtures.distanceCases.count, 3)
        for testCase in fixtures.distanceCases {
            let actual = PharmacyRanking.haversineKm(
                lat1: testCase.lat1,
                lon1: testCase.lon1,
                lat2: testCase.lat2,
                lon2: testCase.lon2
            )
            XCTAssertLessThanOrEqual(
                abs(actual - testCase.expectedKm),
                testCase.toleranceKm,
                "\(testCase.id): got \(actual), expected \(testCase.expectedKm)"
            )
        }
    }

    func testRankingContractTieBreaking() throws {
        let fixtures = try loadFixtures()
        let models = fixtures.rankingCase.pharmacies.map {
            Pharmacy(
                id: $0.id,
                name: $0.name,
                latitude: $0.latitude,
                longitude: $0.longitude,
                address: nil,
                postcode: nil,
                city: nil,
                openingHours: nil,
                phone: nil,
                website: nil
            )
        }
        let ranked = PharmacyRanking.rankPharmacies(
            models,
            userLat: fixtures.rankingCase.userLat,
            userLon: fixtures.rankingCase.userLon,
            at: Date(timeIntervalSince1970: 1_765_699_200)
        )
        XCTAssertEqual(ranked.map(\.id), fixtures.rankingCase.expectedOrder)
    }

    func testBundledPharmaciesLoad() {
        let pharmacies = CopyStore.loadBundledPharmacies(bundle: .main)
        XCTAssertEqual(pharmacies.count, 765)
    }

    func testCopyKeyParityAndHygiene() {
        let store = CopyStore(bundle: .main)
        let en = store.table(for: .en)
        let fi = store.table(for: .fi)
        let sv = store.table(for: .sv)

        XCTAssertFalse(en.isEmpty)
        let enKeys = Set(en.keys)
        XCTAssertEqual(Set(fi.keys), enKeys, "FI keys must match EN keys")
        XCTAssertEqual(Set(sv.keys), enKeys, "SV keys must match EN keys")

        for (locale, dict) in [("en", en), ("fi", fi), ("sv", sv)] {
            for (key, value) in dict {
                XCTAssertFalse(
                    value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "\(locale).\(key) is empty"
                )
                XCTAssertFalse(
                    value.contains("\u{2014}"),
                    "\(locale).\(key) contains forbidden em-dash"
                )
            }
        }
    }

    func testFormatDistanceAndCoordinateValidation() {
        XCTAssertEqual(PharmacyRanking.formatDistance(0.354, locale: .en), "350 m")
        XCTAssertEqual(PharmacyRanking.formatDistance(1.94, locale: .en), "1.9 km")
        XCTAssertEqual(PharmacyRanking.formatDistance(1.94, locale: .fi), "1,9 km")
        XCTAssertEqual(PharmacyRanking.formatDistance(1.94, locale: .sv), "1,9 km")

        XCTAssertEqual(PharmacyRanking.parseCoordinateInput("60,1699") ?? 0, 60.1699, accuracy: 0.0001)
        XCTAssertEqual(PharmacyRanking.parseCoordinateInput(" 24.9384 ") ?? 0, 24.9384, accuracy: 0.0001)
        XCTAssertNil(PharmacyRanking.parseCoordinateInput("abc"))

        XCTAssertTrue(PharmacyRanking.isValidFinlandCoords(latitude: 60.1699, longitude: 24.9384))
        XCTAssertFalse(PharmacyRanking.isValidFinlandCoords(latitude: 50.0, longitude: 24.9384))
        XCTAssertFalse(PharmacyRanking.isValidFinlandCoords(latitude: 60.1699, longitude: 40.0))
    }

    func testUrlAndPhoneSanitization() {
        XCTAssertEqual(PharmacyRanking.sanitizeExternalURL("https://example.fi")?.absoluteString, "https://example.fi")
        XCTAssertEqual(PharmacyRanking.sanitizeExternalURL("http://example.fi")?.absoluteString, "http://example.fi")
        XCTAssertNil(PharmacyRanking.sanitizeExternalURL("javascript:alert(1)"))
        XCTAssertNil(PharmacyRanking.sanitizeExternalURL("data:text/html,<script>"))

        XCTAssertEqual(PharmacyRanking.sanitizeTelURL("+358 300 20200")?.absoluteString, "tel:+35830020200")
        XCTAssertEqual(PharmacyRanking.sanitizeTelURL("+358 9 123456;+358 9 654321")?.absoluteString, "tel:+3589123456")
        XCTAssertNil(PharmacyRanking.sanitizeTelURL("invalid"))
    }

    func testFormatOpeningHoursLocalization() {
        let raw = "Mo-Fr 08:00-20:00; Sa 09:00-18:00; Su,PH off"
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours(raw, locale: .en), [
            "Mon-Fri 08:00-20:00",
            "Sat 09:00-18:00",
            "Sun, Public holidays Closed",
        ])
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours(raw, locale: .fi), [
            "ma-pe 08:00-20:00",
            "la 09:00-18:00",
            "su, pyhäpäivinä suljettu",
        ])
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours(raw, locale: .sv), [
            "mån-fre 08:00-20:00",
            "lör 09:00-18:00",
            "sön, helgdagar stängt",
        ])

        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours("24/7", locale: .en), ["Open 24/7"])
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours("24/7", locale: .fi), ["Avoinna 24/7"])
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours("24/7", locale: .sv), ["Öppet 24/7"])

        XCTAssertEqual(
            OpeningHoursEvaluator.formatOpeningHours("Mo-Fr 09:00-17:00 \"kesäisin; closed\"", locale: .fi),
            ["ma-pe 09:00-17:00 \"kesäisin; closed\""]
        )
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours(nil, locale: .en), [])
        XCTAssertEqual(OpeningHoursEvaluator.formatOpeningHours("   ", locale: .sv), [])
    }

    func testLocalizedCityPresets() {
        let turku = CityPreset.all.first { $0.id == "turku" }
        let espoo = CityPreset.all.first { $0.id == "espoo-tapiola" }
        XCTAssertEqual(turku?.displayName(for: .fi), "Turku")
        XCTAssertEqual(turku?.displayName(for: .sv), "Åbo")
        XCTAssertEqual(espoo?.displayName(for: .sv), "Esbo, Hagalund")

        for preset in CityPreset.all {
            for locale in AppLocale.allCases {
                let label = preset.displayName(for: locale)
                XCTAssertFalse(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                XCTAssertFalse(label.contains("\u{2014}"))
            }
        }
    }

    func testNordicSearchRules() {
        let sample = [
            makeRanked(id: "node/1", name: "Töölön apteekki", address: "Runeberginkatu 40", postcode: "00260", city: "Helsinki"),
            makeRanked(id: "node/2", name: "Kampin apteekki", address: "Urho Kekkosen katu 1", postcode: "00100", city: "Helsinki"),
            makeRanked(id: "node/3", name: "Yliopiston apteekki", address: "Mannerheimintie 5", postcode: "00100", city: "Helsinki"),
            makeRanked(id: "node/4", name: "Turun Keskusapteekki", address: "Yliopistonkatu 22", postcode: "20100", city: "Turku"),
            makeRanked(id: "node/5", name: "Oulun Vanha Apteekki", address: "Kirkkokatu 15", postcode: "90100", city: "Oulu"),
        ]

        XCTAssertEqual(NordicSearch.filter(sample, query: "toolo").map(\.id), ["node/1"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "tolo").map(\.id), ["node/1"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "kampi").map(\.id), ["node/2"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "apteki").count, 5)
        XCTAssertEqual(NordicSearch.filter(sample, query: "yliopistonapteekki").map(\.id), ["node/3"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "helsingfors").map(\.id), ["node/1", "node/2", "node/3"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "åbo").map(\.id), ["node/4"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "uleåborg").map(\.id), ["node/5"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "mannerheimintie helsinki").map(\.id), ["node/3"])
        XCTAssertEqual(NordicSearch.filter(sample, query: "kampi turku"), [])
        XCTAssertEqual(NordicSearch.filter(sample, query: "   ").count, 5)
    }

    private func makeRanked(
        id: String,
        name: String,
        address: String,
        postcode: String,
        city: String
    ) -> RankedPharmacy {
        RankedPharmacy(
            pharmacy: Pharmacy(
                id: id,
                name: name,
                latitude: 60.17,
                longitude: 24.94,
                address: address,
                postcode: postcode,
                city: city,
                openingHours: nil,
                phone: nil,
                website: nil
            ),
            distanceKm: 0.5,
            status: .unknown
        )
    }
}
