import Foundation

/// The language of the app's texts, dates, numbers and units, including everything it exports.
public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case turkish = "tr"
    case english = "en"
    case german = "de"
    case french = "fr"

    public static let storageKey = "appLanguage"

    public var id: String { rawValue }

    /// The language in its own words, so that it can be found from any other language.
    public var name: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "English"
        case .german: return "Deutsch"
        case .french: return "Français"
        }
    }

    /// British English, because the app writes the day before the month.
    public var locale: Locale {
        switch self {
        case .turkish: return Locale(identifier: "tr_TR")
        case .english: return Locale(identifier: "en_GB")
        case .german: return Locale(identifier: "de_DE")
        case .french: return Locale(identifier: "fr_FR")
        }
    }

    // MARK: Current language

    private final class Selection: @unchecked Sendable {
        private let lock = NSLock()
        private var language = AppLanguage.turkish
        var value: AppLanguage {
            get { lock.withLock { language } }
            set { lock.withLock { language = newValue } }
        }
    }

    private static let selection = Selection()
    /// Replaces `current` for one piece of work, so that tests in different languages can run side by side.
    @TaskLocal public static var override: AppLanguage?

    public static var current: AppLanguage {
        get { override ?? selection.value }
        set { selection.value = newValue }
    }

    /// The stored choice. Without one, people who used the app while it was only Turkish keep Turkish; others get
    /// the first language of their Mac that the app speaks, or English.
    public static func saved(in defaults: UserDefaults, isExistingUser: Bool, preferred: [String] = Locale.preferredLanguages) -> AppLanguage {
        if let stored = defaults.string(forKey: storageKey).flatMap(AppLanguage.init) { return stored }
        if isExistingUser { return .turkish }
        return preferred.lazy.compactMap { AppLanguage(rawValue: String($0.prefix { $0 != "-" && $0 != "_" })) }.first ?? .english
    }
}
