import Foundation

final class CopyStore: Sendable {
    static let shared = CopyStore()

    private let tables: [AppLocale: [String: String]]

    init(bundle: Bundle = .main) {
        var loaded: [AppLocale: [String: String]] = [:]
        for locale in AppLocale.allCases {
            if let url = bundle.url(forResource: locale.rawValue, withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let dict = try? JSONDecoder().decode([String: String].self, from: data) {
                loaded[locale] = dict
            }
        }
        self.tables = loaded
    }

    func table(for locale: AppLocale) -> [String: String] {
        tables[locale] ?? [:]
    }

    func text(_ key: String, locale: AppLocale, params: [String: String] = [:]) -> String {
        var template = tables[locale]?[key] ?? tables[.en]?[key] ?? key
        for (paramKey, paramValue) in params {
            template = template.replacingOccurrences(of: "{\(paramKey)}", with: paramValue)
        }
        return template
    }

    static func loadBundledPharmacies(bundle: Bundle = .main) -> [Pharmacy] {
        guard let url = bundle.url(forResource: "pharmacies", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pharmacies = try? JSONDecoder().decode([Pharmacy].self, from: data)
        else {
            return []
        }
        return pharmacies
    }
}
