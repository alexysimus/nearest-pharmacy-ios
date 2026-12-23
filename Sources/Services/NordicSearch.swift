import Foundation

/// Lightweight zero-dependency Nordic local search (ADR-007).
/// Supports Unicode NFD diacritic folding, multi-token AND, compact no-space match,
/// Finnish double-letter collapse + bounded Damerau-Levenshtein <= 1 (len >= 4),
/// and FI/SV major-city aliases while preserving caller ranking order.
enum NordicSearch {
    private static let cityAliases: [String: String] = [
        "helsingfors": "helsinki",
        "helsinki": "helsingfors",
        "esbo": "espoo",
        "espoo": "esbo",
        "vanda": "vantaa",
        "vantaa": "vanda",
        "abo": "turku",
        "turku": "abo",
        "tammerfors": "tampere",
        "tampere": "tammerfors",
        "uleaborg": "oulu",
        "oulu": "uleaborg",
    ]

    static func foldText(_ input: String) -> String {
        let decomposed = input.lowercased().decomposedStringWithCanonicalMapping
        var result = ""
        result.reserveCapacity(decomposed.count)

        var lastWasSpace = true
        for scalar in decomposed.unicodeScalars {
            if (0x0300...0x036F).contains(scalar.value) {
                continue
            }
            let isAsciiAlphaNum =
                (0x61...0x7A).contains(scalar.value) ||
                (0x30...0x39).contains(scalar.value)
            if isAsciiAlphaNum {
                result.unicodeScalars.append(scalar)
                lastWasSpace = false
            } else if !lastWasSpace {
                result.append(" ")
                lastWasSpace = true
            }
        }
        return result.trimmingCharacters(in: .whitespaces)
    }

    static func collapseDoubles(_ token: String) -> String {
        var result = ""
        result.reserveCapacity(token.count)
        var previous: Character?
        for ch in token where ch != previous {
            result.append(ch)
            previous = ch
        }
        return result
    }

    static func withinEditDistanceOne(_ lhs: String, _ rhs: String) -> Bool {
        if lhs == rhs { return true }
        let a = Array(lhs)
        let b = Array(rhs)
        if abs(a.count - b.count) > 1 { return false }

        let la = a.count
        let lb = b.count
        var i = 0
        var j = 0
        var edits = 0

        while i < la && j < lb {
            if a[i] == b[j] {
                i += 1
                j += 1
                continue
            }
            edits += 1
            if edits > 1 { return false }
            if la == lb && i + 1 < la && j + 1 < lb && a[i] == b[j + 1] && a[i + 1] == b[j] {
                i += 2
                j += 2
            } else if la > lb {
                i += 1
            } else if lb > la {
                j += 1
            } else {
                i += 1
                j += 1
            }
        }
        return edits + (la - i) + (lb - j) <= 1
    }

    private static func tokenMatches(_ token: String, words: [String], compact: String) -> Bool {
        if compact.contains(token) { return true }
        let collapsed = collapseDoubles(token)
        if token.count >= 4 && collapseDoubles(compact).contains(collapsed) {
            return true
        }

        for word in words {
            if word.contains(token) { return true }
            if token.count >= 4 {
                if collapseDoubles(word).contains(collapsed) { return true }
                if withinEditDistanceOne(token, word) { return true }
                if withinEditDistanceOne(collapsed, collapseDoubles(word)) { return true }
            }
        }
        return false
    }

    static func filter(_ items: [RankedPharmacy], query: String) -> [RankedPharmacy] {
        let foldedQuery = foldText(query)
        if foldedQuery.isEmpty { return items }

        let tokens = foldedQuery.split(separator: " ").map(String.init)
        return items.filter { ranked in
            let p = ranked.pharmacy
            let rawHaystack = [p.name, p.address ?? "", p.postcode ?? "", p.city ?? ""].joined(separator: " ")
            let foldedHaystack = foldText(rawHaystack)
            let words = foldedHaystack.split(separator: " ").map(String.init)
            let compact = words.joined()

            return tokens.allSatisfy { token in
                if tokenMatches(token, words: words, compact: compact) { return true }
                if let alias = cityAliases[token] {
                    return tokenMatches(alias, words: words, compact: compact)
                }
                return false
            }
        }
    }
}
