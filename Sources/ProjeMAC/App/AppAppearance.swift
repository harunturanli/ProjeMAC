import AppKit
import ProjeMACCore

/// Light/dark choice for the whole app. It is a user preference, so it is not stored in the project file.
enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "Sistem"
    case light = "Açık"
    case dark = "Karanlık"

    static let storageKey = "appAppearance"

    var id: String { rawValue }
    var title: String { L(key: rawValue) }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon.fill"
        }
    }

    /// Nil follows the macOS setting.
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    static func saved(in defaults: UserDefaults = .standard) -> AppAppearance {
        defaults.string(forKey: storageKey).flatMap(AppAppearance.init) ?? .system
    }

    @MainActor
    func apply() { NSApp.appearance = nsAppearance }
}
