import Foundation

/// The regional choices of one project. They are independent of the app's language; without a country the project is
/// written as the language writes it. The other fields are the user's own choices, which a new country does not change.
public struct RegionalSettings: Codable, Equatable, Sendable {
    /// Two letters, such as "TR"
    public var country: String?
    /// One of `RegionalFormat.datePatterns`
    public var datePattern: String?
    public var usesTwelveHours: Bool?
    public var decimalSeparator: String?
    /// Empty for none
    public var groupingSeparator: String?
    /// 1 is Sunday, as in `Calendar`
    public var firstWeekday: Int?

    public init(country: String? = nil) { self.country = country }
}

/// What a country writes and when it rests, from the region data of macOS. Works without a connection.
public struct CountryProfile: Sendable {
    public let code: String
    public let datePattern: String
    public let usesTwelveHours: Bool
    public let decimalSeparator: String
    public let groupingSeparator: String
    public let currencyCode: String?
    public let firstWeekday: Int
    /// Monday is 0
    public let weekend: Set<Int>
    let locale: Locale
    let isSymbolFirst: Bool
    let hasSymbolSpace: Bool
    let isPercentFirst: Bool
    let hasPercentSpace: Bool

    private final class Cache: @unchecked Sendable {
        private let lock = NSLock()
        private var profiles: [String: CountryProfile] = [:]
        func profile(_ code: String) -> CountryProfile {
            lock.withLock {
                if let known = profiles[code] { return known }
                let new = CountryProfile(code: code)
                profiles[code] = new
                return new
            }
        }
    }

    private static let cache = Cache()

    public static func of(_ code: String) -> CountryProfile { cache.profile(code.uppercased()) }

    /// The name in the app's language.
    public static func name(_ code: String, in language: AppLanguage = .current) -> String {
        language.locale.localizedString(forRegionCode: code) ?? code
    }

    private init(code: String) {
        // The language most people there use decides how numbers and dates look; digits and calendar stay the common ones
        var parts = Locale.Components(identifier: Locale.Language(identifier: "und-\(code)").maximalIdentifier)
        parts.region = Locale.Region(code)
        parts.numberingSystem = Locale.NumberingSystem("latn")
        parts.calendar = .gregorian
        let locale = Locale(components: parts)
        self.code = code
        self.locale = locale
        datePattern = Self.simplified(DateFormatter.dateFormat(fromTemplate: "yyyyMMdd", options: 0, locale: locale) ?? "")
        usesTwelveHours = (DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? "").contains("a")
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        let money = formatter.positiveFormat ?? ""
        isSymbolFirst = Self.isFirst("¤", in: money)
        hasSymbolSpace = money.contains(where: \.isWhitespace)
        formatter.numberStyle = .percent
        let percent = formatter.positiveFormat ?? ""
        isPercentFirst = Self.isFirst("%", in: percent)
        hasPercentSpace = percent.contains(where: \.isWhitespace)
        formatter.numberStyle = .decimal
        decimalSeparator = formatter.decimalSeparator ?? "."
        groupingSeparator = formatter.groupingSeparator ?? ""
        currencyCode = locale.currency?.identifier

        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        firstWeekday = calendar.firstWeekday
        // 1 January 2024 was a Monday
        weekend = Set((0..<7).filter { calendar.isDateInWeekend(Date(timeIntervalSince1970: 1_704_110_400 + Double($0) * 86_400)) })
    }

    private static func isFirst(_ sign: Character, in format: String) -> Bool {
        guard let place = format.firstIndex(of: sign), let digit = format.firstIndex(where: { "#0".contains($0) }) else { return false }
        return place < digit
    }

    /// Order and separator without the words and marks some languages add: "dd.MM.yyyy 'г'." becomes "dd.MM.yyyy".
    private static func simplified(_ pattern: String) -> String {
        let fields = "dMy".compactMap { letter in pattern.firstIndex { $0 == letter }.map { ($0, letter) } }.sorted { $0.0 < $1.0 }
        guard fields.count == 3 else { return "yyyy-MM-dd" }
        let separator = pattern.first { "./-".contains($0) } ?? "/"
        return fields.map { $0.1 == "y" ? "yyyy" : String(repeating: $0.1, count: 2) }.joined(separator: String(separator))
    }
}

/// Writes and reads dates, times, numbers and money the way one project wants them.
public struct RegionalFormat: Equatable, Sendable {
    public static let datePatterns = ["dd.MM.yyyy", "dd/MM/yyyy", "dd-MM-yyyy", "MM/dd/yyyy", "yyyy-MM-dd", "yyyy/MM/dd", "dd MMM yyyy"]
    public static let decimalSeparators = [",", "."]
    public static let groupingSeparators = [".", ",", " ", "’", ""]

    public let settings: RegionalSettings

    public init(_ settings: RegionalSettings = RegionalSettings()) { self.settings = settings }

    private var profile: CountryProfile? { settings.country.map(CountryProfile.of) }

    // MARK: Rules

    public var datePattern: String { settings.datePattern ?? profile?.datePattern ?? DateText.pattern(.current) }
    public var usesTwelveHours: Bool { settings.usesTwelveHours ?? profile?.usesTwelveHours ?? false }
    public var decimalSeparator: String {
        settings.decimalSeparator ?? profile?.decimalSeparator ?? (AppLanguage.current == .english ? "." : ",")
    }
    /// Never the same as the decimal separator, which would make numbers unreadable.
    public var groupingSeparator: String {
        let wanted = settings.groupingSeparator ?? profile?.groupingSeparator ?? AppLanguage.current.locale.groupingSeparator ?? ""
        guard wanted == decimalSeparator else { return wanted }
        return wanted == "," ? "." : ","
    }
    public var firstWeekday: Int { settings.firstWeekday ?? profile?.firstWeekday ?? 2 }
    /// Monday is 0
    public var weekend: Set<Int> { profile?.weekend ?? [5, 6] }
    public var defaultCurrency: String { profile?.currencyCode ?? "TRY" }

    /// The days of a week in order; Monday is 0.
    public var weekdays: [Int] { (0..<7).map { ($0 + firstWeekday + 5) % 7 } }

    /// For the controls of macOS: words in the app's language, habits of the region.
    public var locale: Locale {
        guard settings != RegionalSettings() else { return AppLanguage.current.locale }
        var parts = Locale.Components(locale: AppLanguage.current.locale)
        if let country = settings.country { parts.region = Locale.Region(country) }
        parts.hourCycle = usesTwelveHours ? .oneToTwelve : .zeroToTwentyThree
        parts.firstDayOfWeek = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday][(firstWeekday + 6) % 7]
        return Locale(components: parts)
    }

    // MARK: Dates

    public func date(_ epoch: Int64) -> String { DateText.format(epoch, pattern: datePattern) }

    /// With a year of two digits, for narrow columns.
    public func shortDate(_ epoch: Int64) -> String {
        DateText.format(epoch, pattern: datePattern.replacingOccurrences(of: "yyyy", with: "yy"))
    }

    public func dateTime(_ epoch: Int64) -> String { "\(date(epoch)) \(time(Int((epoch % 86_400 + 86_400) % 86_400) / 60))" }

    /// Minutes since midnight as "13:30" or "1:30 PM".
    public func time(_ minute: Int) -> String {
        guard usesTwelveHours else { return String(format: "%02d:%02d", minute / 60, minute % 60) }
        let hour = minute / 60 % 24
        return String(format: "%d:%02d %@", (hour + 11) % 12 + 1, minute % 60, hour < 12 ? "AM" : "PM")
    }

    public func parseDate(_ text: String, defaultYear: Int) -> Int64? {
        let pattern = datePattern
        let isMonthFirst = (pattern.firstIndex(of: "M") ?? pattern.endIndex) < (pattern.firstIndex(of: "d") ?? pattern.endIndex)
        return DateText.parse(text, defaultYear: defaultYear, isMonthFirst: isMonthFirst)
    }

    // MARK: Numbers

    /// At most two decimals; `parseNumber` reads it back.
    public func number(_ value: Double) -> String { string(value, decimals: 2) }

    public func parseNumber(_ text: String) -> Double? { NumberText.parse(text, isPointDecimal: decimalSeparator != ",") }

    public func percent(_ value: Double) -> String {
        guard let profile else {
            let number = number(value)
            switch AppLanguage.current {
            case .turkish: return "%" + number
            case .english: return number + "%"
            case .german, .french: return number + "\u{A0}%"
            }
        }
        let space = profile.hasPercentSpace ? "\u{A0}" : ""
        return profile.isPercentFirst ? "%" + space + number(value) : number(value) + space + "%"
    }

    /// The amount in the currency it was entered in; it is never converted.
    public func money(_ amount: Double, currencyCode: String) -> String {
        let number = string(amount, decimals: 0)
        let symbol = CurrencyText.symbol(for: currencyCode)
        guard let profile else {
            switch AppLanguage.current {
            case .turkish, .english: return symbol + number
            case .german, .french: return number + "\u{A0}" + symbol.trimmingCharacters(in: .whitespaces)
            }
        }
        // A code such as "CHF" always needs a space
        let space = profile.hasSymbolSpace || symbol.hasSuffix(" ") ? "\u{A0}" : ""
        let sign = symbol.trimmingCharacters(in: .whitespaces)
        return profile.isSymbolFirst ? sign + space + number : number + space + sign
    }

    private func string(_ value: Double, decimals: Int) -> String {
        let formatter = NumberFormatter()
        // The locale first, because it resets the separators. It also knows where India puts them.
        formatter.locale = profile?.locale ?? AppLanguage.current.locale
        formatter.numberStyle = .decimal
        if settings.country != nil || settings.decimalSeparator != nil || settings.groupingSeparator != nil {
            formatter.decimalSeparator = decimalSeparator
            formatter.groupingSeparator = groupingSeparator
            formatter.usesGroupingSeparator = !groupingSeparator.isEmpty
        }
        formatter.maximumFractionDigits = decimals
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(decimals)f", value)
    }
}
