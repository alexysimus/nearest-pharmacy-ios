import Foundation

/// Europe/Helsinki opening-hours evaluator.
/// Mirrors shared/reference/opening_hours.py and the sibling Web implementation 1:1.
/// Missing or unsupported OSM syntax always returns nil (unknown), never false (closed).
enum OpeningHoursEvaluator {
    static let helsinkiTimeZone = TimeZone(identifier: "Europe/Helsinki")!

    private static let dayIndex: [String: Int] = [
        "Mo": 0, "Tu": 1, "We": 2, "Th": 3, "Fr": 4, "Sa": 5, "Su": 6,
    ]

    private static let ruleRegex: NSRegularExpression = {
        let day = "(?:Mo|Tu|We|Th|Fr|Sa|Su)"
        let selector =
            "(?:PH\\s+\(day)(?:\\s*[-,]\\s*\(day))*" +
            "|\(day)\\s+PH" +
            "|PH" +
            "|\(day)(?:\\s*[-,]\\s*(?:\(day)|PH))*)"
        let pattern =
            "^\\s*(\(selector))?\\s*" +
            "(off|closed|24/7|\\d{1,2}:\\d{2}\\s*-\\s*\\d{1,2}:\\d{2}" +
            "(?:\\s*,\\s*\\d{1,2}:\\d{2}\\s*-\\s*\\d{1,2}:\\d{2})*)" +
            "(?:\\s*\"[^\"]*\")?\\s*$"
        return try! NSRegularExpression(pattern: pattern)
    }()

    private static let tokenRegex = try! NSRegularExpression(
        pattern: "\\b(Mo|Tu|We|Th|Fr|Sa|Su|PH|off|closed)\\b"
    )

    private static let quotedSegmentRegex = try! NSRegularExpression(pattern: "\"[^\"]*\"")
    private static let commaTightRegex = try! NSRegularExpression(pattern: ",(?=\\S)")
    private static let multiSpaceRegex = try! NSRegularExpression(pattern: "\\s+")

    private static let holidayLock = NSLock()
    private static var holidayCache: [Int: Set<String>] = [:]

    private static let utcCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    private static let helsinkiCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = helsinkiTimeZone
        return cal
    }()

    private enum PhMode {
        case ignore
        case only
        case or
        case and
    }

    private struct Selector {
        let days: Set<Int>?
        let phMode: PhMode
    }

    private struct TimeRange {
        let startMin: Int
        let endMin: Int
        let endsAt24: Bool
    }

    private struct ParsedRule {
        let selector: Selector
        let ranges: [TimeRange]
    }

    private struct DayKey {
        let year: Int
        let month: Int
        let day: Int

        var formatted: String {
            String(format: "%04d-%02d-%02d", year, month, day)
        }

        var utcDate: Date {
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day
            components.hour = 12
            return utcCalendar.date(from: components)!
        }

        /// ISO weekday converted to Monday = 0 ... Sunday = 6
        var mondayIndex: Int {
            let weekday = utcCalendar.component(.weekday, from: utcDate)
            // Apple Calendar: Sunday = 1, Monday = 2, ..., Saturday = 7
            return (weekday + 5) % 7
        }

        func addingDays(_ delta: Int) -> DayKey {
            let shifted = utcCalendar.date(byAdding: .day, value: delta, to: utcDate)!
            let comps = utcCalendar.dateComponents([.year, .month, .day], from: shifted)
            return DayKey(year: comps.year!, month: comps.month!, day: comps.day!)
        }
    }

    private static func easterSunday(year: Int) -> DayKey {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = ((h + l - 7 * m + 114) % 31) + 1
        return DayKey(year: year, month: month, day: day)
    }

    private static func saturdayBetween(year: Int, month: Int, first: Int, last: Int) -> DayKey {
        for day in first...last {
            let candidate = DayKey(year: year, month: month, day: day)
            if candidate.mondayIndex == 5 {
                return candidate
            }
        }
        return DayKey(year: year, month: month, day: first)
    }

    /// Returns Finnish public holidays for the given year.
    /// Includes Midsummer Eve and Christmas Eve per ADR-004.
    static func finnishPublicHolidays(year: Int) -> Set<String> {
        holidayLock.lock()
        if let cached = holidayCache[year] {
            holidayLock.unlock()
            return cached
        }
        holidayLock.unlock()

        let easter = easterSunday(year: year)
        let midsummerDay = saturdayBetween(year: year, month: 6, first: 20, last: 26)
        let midsummerEve = midsummerDay.addingDays(-1)

        var allSaints = DayKey(year: year, month: 10, day: 31)
        for offset in 0..<7 {
            let candidate = DayKey(year: year, month: 10, day: 31).addingDays(offset)
            if candidate.mondayIndex == 5 {
                allSaints = candidate
                break
            }
        }

        let holidays: Set<String> = [
            DayKey(year: year, month: 1, day: 1).formatted,
            DayKey(year: year, month: 1, day: 6).formatted,
            easter.addingDays(-2).formatted,
            easter.formatted,
            easter.addingDays(1).formatted,
            DayKey(year: year, month: 5, day: 1).formatted,
            easter.addingDays(39).formatted,
            easter.addingDays(49).formatted,
            midsummerEve.formatted,
            midsummerDay.formatted,
            allSaints.formatted,
            DayKey(year: year, month: 12, day: 6).formatted,
            DayKey(year: year, month: 12, day: 24).formatted,
            DayKey(year: year, month: 12, day: 25).formatted,
            DayKey(year: year, month: 12, day: 26).formatted,
        ]

        holidayLock.lock()
        holidayCache[year] = holidays
        holidayLock.unlock()
        return holidays
    }

    private static func parseWeekdays(_ selector: String) -> Set<Int>? {
        var days = Set<Int>()
        for rawPart in selector.split(separator: ",", omittingEmptySubsequences: false) {
            let part = rawPart.trimmingCharacters(in: .whitespaces)
            if part.contains("-") {
                let bounds = part.split(separator: "-", maxSplits: 1).map {
                    $0.trimmingCharacters(in: .whitespaces)
                }
                guard bounds.count == 2,
                      let start = dayIndex[bounds[0]],
                      let end = dayIndex[bounds[1]]
                else {
                    return nil
                }
                var current = start
                for _ in 0..<7 {
                    days.insert(current)
                    if current == end { break }
                    current = (current + 1) % 7
                }
            } else if let idx = dayIndex[part] {
                days.insert(idx)
            } else {
                return nil
            }
        }
        return days
    }

    private static func parseSelector(_ raw: String?) -> Selector? {
        guard let raw else {
            return Selector(days: nil, phMode: .ignore)
        }
        let text = raw.trimmingCharacters(in: .whitespaces)
        if text.isEmpty {
            return Selector(days: nil, phMode: .ignore)
        }
        if text == "PH" {
            return Selector(days: [], phMode: .only)
        }

        let parts = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        if parts.count == 2, parts.contains("PH") {
            let weekdayPart = parts[1] == "PH" ? parts[0] : parts[1]
            guard let days = parseWeekdays(weekdayPart) else { return nil }
            return Selector(days: days, phMode: .and)
        }
        if parts.count != 1 {
            return nil
        }

        var pieces = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        if let phIndex = pieces.firstIndex(of: "PH") {
            pieces.remove(at: phIndex)
            if pieces.isEmpty {
                return Selector(days: [], phMode: .only)
            }
            guard let days = parseWeekdays(pieces.joined(separator: ",")) else { return nil }
            return Selector(days: days, phMode: .or)
        }

        guard let days = parseWeekdays(text) else { return nil }
        return Selector(days: days, phMode: .ignore)
    }

    private static func selectorMatches(_ selector: Selector, day: DayKey) -> Bool {
        let weekdayMatches = selector.days == nil || selector.days!.contains(day.mondayIndex)
        if selector.phMode == .ignore {
            return weekdayMatches
        }
        let isHoliday = finnishPublicHolidays(year: day.year).contains(day.formatted)
        switch selector.phMode {
        case .ignore: return weekdayMatches
        case .only: return isHoliday
        case .or: return weekdayMatches || isHoliday
        case .and: return weekdayMatches && isHoliday
        }
    }

    private static func parseMinutes(_ text: String, allow24: Bool) -> Int? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              minute >= 0, minute <= 59, hour >= 0
        else {
            return nil
        }
        if hour == 24 && minute == 0 && allow24 {
            return 0
        }
        if hour > 23 {
            return nil
        }
        return hour * 60 + minute
    }

    private static func parseRules(_ value: String) -> [ParsedRule]? {
        var rules: [ParsedRule] = []
        for rawRule in value.split(separator: ";", omittingEmptySubsequences: false) {
            let segment = String(rawRule)
            if segment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                continue
            }
            let nsSegment = segment as NSString
            let fullRange = NSRange(location: 0, length: nsSegment.length)
            guard let match = ruleRegex.firstMatch(in: segment, options: [], range: fullRange) else {
                return nil
            }
            let daysRange = match.range(at: 1)
            let daysText: String? = daysRange.location != NSNotFound ? nsSegment.substring(with: daysRange) : nil
            guard let selector = parseSelector(daysText) else { return nil }

            let bodyRange = match.range(at: 2)
            guard bodyRange.location != NSNotFound else { return nil }
            let body = nsSegment.substring(with: bodyRange).trimmingCharacters(in: .whitespaces)

            if body == "off" || body == "closed" {
                rules.append(ParsedRule(selector: selector, ranges: []))
                continue
            }
            if body == "24/7" {
                rules.append(ParsedRule(selector: selector, ranges: [TimeRange(startMin: 0, endMin: 0, endsAt24: true)]))
                continue
            }

            var ranges: [TimeRange] = []
            for rawRange in body.split(separator: ",") {
                let bounds = rawRange.split(separator: "-", maxSplits: 1).map(String.init)
                guard bounds.count == 2 else { return nil }
                let startMin = parseMinutes(bounds[0], allow24: false)
                let endsAt24 = bounds[1].trimmingCharacters(in: .whitespaces) == "24:00"
                let endMin = parseMinutes(bounds[1], allow24: true)
                guard let s = startMin, let e = endMin else { return nil }
                if s == e && !endsAt24 { return nil }
                ranges.append(TimeRange(startMin: s, endMin: e, endsAt24: endsAt24))
            }
            rules.append(ParsedRule(selector: selector, ranges: ranges))
        }
        return rules.isEmpty ? nil : rules
    }

    private static func effectiveRanges(rules: [ParsedRule], day: DayKey) -> [TimeRange] {
        var effective: [TimeRange] = []
        for rule in rules where selectorMatches(rule.selector, day: day) {
            effective = rule.ranges
        }
        return effective
    }

    /// Evaluates whether a pharmacy is open at the given instant in `Europe/Helsinki`.
    /// Returns `nil` when hours are missing or use unsupported syntax.
    static func isOpen(openingHours: String?, at instant: Date) -> Bool? {
        guard let raw = openingHours else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return nil }
        if value == "24/7" { return true }

        guard let rules = parseRules(value) else { return nil }

        let comps = helsinkiCalendar.dateComponents([.year, .month, .day, .hour, .minute], from: instant)
        guard let year = comps.year,
              let month = comps.month,
              let day = comps.day,
              let hour = comps.hour,
              let minute = comps.minute
        else {
            return nil
        }

        let today = DayKey(year: year, month: month, day: day)
        let yesterday = today.addingDays(-1)
        let now = (hour % 24) * 60 + minute

        for range in effectiveRanges(rules: rules, day: yesterday) {
            if !range.endsAt24 && range.endMin < range.startMin && now < range.endMin {
                return true
            }
        }

        for range in effectiveRanges(rules: rules, day: today) {
            if range.endsAt24 {
                if now >= range.startMin { return true }
            } else if range.endMin > range.startMin {
                if now >= range.startMin && now < range.endMin { return true }
            } else if now >= range.startMin {
                return true
            }
        }

        return false
    }

    static func status(openingHours: String?, at instant: Date) -> PharmacyStatus {
        guard let open = isOpen(openingHours: openingHours, at: instant) else {
            return .unknown
        }
        return open ? .open : .closed
    }

    private static let tokenMaps: [AppLocale: [String: String]] = [
        .en: [
            "Mo": "Mon", "Tu": "Tue", "We": "Wed", "Th": "Thu", "Fr": "Fri",
            "Sa": "Sat", "Su": "Sun", "PH": "Public holidays",
            "off": "Closed", "closed": "Closed",
        ],
        .fi: [
            "Mo": "ma", "Tu": "ti", "We": "ke", "Th": "to", "Fr": "pe",
            "Sa": "la", "Su": "su", "PH": "pyhäpäivinä",
            "off": "suljettu", "closed": "suljettu",
        ],
        .sv: [
            "Mo": "mån", "Tu": "tis", "We": "ons", "Th": "tor", "Fr": "fre",
            "Sa": "lör", "Su": "sön", "PH": "helgdagar",
            "off": "stängt", "closed": "stängt",
        ],
    ]

    private static let open247Labels: [AppLocale: String] = [
        .en: "Open 24/7",
        .fi: "Avoinna 24/7",
        .sv: "Öppet 24/7",
    ]

    private static func splitRulesOutsideQuotes(_ value: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var inQuotes = false
        for ch in value {
            if ch == "\"" {
                inQuotes.toggle()
                current.append(ch)
            } else if ch == ";" && !inQuotes {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { parts.append(trimmed) }
                current = ""
            } else {
                current.append(ch)
            }
        }
        let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { parts.append(trimmed) }
        return parts
    }

    private static func replaceTokens(in segment: String, using map: [String: String]) -> String {
        let withSpaces = commaTightRegex.stringByReplacingMatches(
            in: segment,
            options: [],
            range: NSRange(location: 0, length: (segment as NSString).length),
            withTemplate: ", "
        )

        let nsText = withSpaces as NSString
        let matches = tokenRegex.matches(
            in: withSpaces,
            options: [],
            range: NSRange(location: 0, length: nsText.length)
        )
        let result = NSMutableString(string: withSpaces)
        for match in matches.reversed() {
            let token = nsText.substring(with: match.range)
            if let replacement = map[token] {
                result.replaceCharacters(in: match.range, with: replacement)
            }
        }

        return multiSpaceRegex.stringByReplacingMatches(
            in: result as String,
            options: [],
            range: NSRange(location: 0, length: result.length),
            withTemplate: " "
        )
    }

    /// Render-time formatter for canonical OSM `opening_hours` strings.
    /// Preserves quoted comments (for example `"kesäisin"`) verbatim.
    static func formatOpeningHours(_ openingHours: String?, locale: AppLocale) -> [String] {
        guard let raw = openingHours else { return [] }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [] }
        let open247 = open247Labels[locale] ?? "Open 24/7"
        if trimmed == "24/7" { return [open247] }

        let map = tokenMaps[locale] ?? tokenMaps[.en]!
        return splitRulesOutsideQuotes(trimmed).map { rule in
            if rule == "24/7" { return open247 }

            let nsRule = rule as NSString
            let quoteMatches = quotedSegmentRegex.matches(
                in: rule,
                options: [],
                range: NSRange(location: 0, length: nsRule.length)
            )
            if quoteMatches.isEmpty {
                return replaceTokens(in: rule, using: map).trimmingCharacters(in: .whitespaces)
            }

            var output = ""
            var cursor = 0
            for match in quoteMatches {
                if match.range.location > cursor {
                    let plainRange = NSRange(location: cursor, length: match.range.location - cursor)
                    output += replaceTokens(in: nsRule.substring(with: plainRange), using: map)
                }
                output += nsRule.substring(with: match.range)
                cursor = match.range.location + match.range.length
            }
            if cursor < nsRule.length {
                let tailRange = NSRange(location: cursor, length: nsRule.length - cursor)
                output += replaceTokens(in: nsRule.substring(with: tailRange), using: map)
            }
            return output.trimmingCharacters(in: .whitespaces)
        }
    }
}
