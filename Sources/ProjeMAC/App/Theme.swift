import AppKit
import SwiftUI

extension Color {
    /// One value for light and one for dark mode.
    init(light: UInt32, dark: UInt32) {
        let pair = (light: NSColor(hex: light), dark: NSColor(hex: dark))
        self.init(nsColor: NSColor(name: nil) { $0.isDark ? pair.dark : pair.light })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    /// Contrast as WCAG 2.2 defines it, from 1 to 21. Both colors have to be opaque.
    func contrast(to other: NSColor) -> CGFloat {
        func luminance(_ color: NSColor) -> CGFloat {
            guard let c = color.usingColorSpace(.sRGB) else { return 0 }
            func linear(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
        }
        let (a, b) = (luminance(self), luminance(other))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// The color itself, or the nearest shade of it that can be read on `background`.
    func readable(on background: NSColor, minimum: CGFloat = 4.5) -> NSColor {
        let base = usingColorSpace(.sRGB) ?? self
        let isDarkBackground = background.contrast(to: .white) > background.contrast(to: .black)
        for step in 0...20 {
            let color = base.blended(withFraction: CGFloat(step) / 20, of: isDarkBackground ? .white : .black) ?? base
            if color.contrast(to: background) >= minimum { return color }
        }
        return isDarkBackground ? .white : .black
    }
}

private extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }
}

/// What a command does, which decides the color of its icon. Titles stay in the text color.
enum NavRole: CaseIterable {
    /// Editing and everything without a meaning of its own
    case neutral
    /// The main functions: views, links, calendar, import
    case primary
    /// Adds or keeps something
    case positive
    /// Undoes a link or leaves automatic planning
    case warning
    /// Deletes
    case destructive
    /// Reports, comparison and everything that leaves the app
    case analysis
    /// Information and help
    case helper

    var color: Color {
        switch self {
        case .neutral: .primary
        default: Color(light: Self.hex(self).light, dark: Self.hex(self).dark)
        }
    }

    static func hex(_ role: NavRole) -> (light: UInt32, dark: UInt32) {
        switch role {
        case .neutral: (0x262626, 0xE6E6E6)
        case .primary: (0x1B62BF, 0x74B4FF)
        case .positive: (0x19722F, 0x63CF7B)
        case .warning: (0x9C4A06, 0xFFB257)
        case .destructive: (0xBE2626, 0xFF8F87)
        case .analysis: (0x7139B8, 0xCBA4FF)
        case .helper: (0x0B6B73, 0x63D2D9)
        }
    }
}

/// The colors and measures of menus and navigation. The selection follows the accent color chosen in macOS.
enum NavTheme {
    /// What lies behind the buttons: the top strip with the tint of a group
    static func surface(isDark: Bool) -> NSColor { NSColor(hex: isDark ? 0x383838 : 0xECECEC) }

    static let hoverOpacity = 0.09
    static let pressedOpacity = 0.2
    static let selectedOpacity = 0.16
    static let radius: CGFloat = 6
    static let animation = Animation.easeOut(duration: 0.14)

    /// Behind white text
    static var selectionFill: Color { following { accent, _ in selectionFill(accent: accent) } }
    /// Text and icon on a light tint of the accent color
    static var selectionText: Color { following(selectionText) }

    static func selectionFill(accent: NSColor) -> NSColor {
        let base = accent.usingColorSpace(.sRGB) ?? accent
        for step in 0...20 {
            let color = base.blended(withFraction: CGFloat(step) / 20, of: .black) ?? base
            if color.contrast(to: .white) >= 4.5 { return color }
        }
        return .black
    }

    static func selectionText(accent: NSColor, isDark: Bool) -> NSColor {
        accent.readable(on: selectedSurface(accent: accent, isDark: isDark))
    }

    /// The tint at its strongest, with the pointer over it
    static func selectedSurface(accent: NSColor, isDark: Bool) -> NSColor {
        let surface = surface(isDark: isDark)
        return surface.blended(withFraction: selectedOpacity + hoverOpacity, of: accent.usingColorSpace(.sRGB) ?? accent) ?? surface
    }

    private static func following(_ make: @escaping (_ accent: NSColor, _ isDark: Bool) -> NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            var color = NSColor.controlAccentColor
            appearance.performAsCurrentDrawingAppearance { color = make(NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? .black, appearance.isDark) }
            return color
        })
    }
}

/// Every button in the ribbon, the panels and the command palette: normal, under the pointer, pressed, selected, with the
/// keyboard focus and disabled. A selection also has an outline and a mark, so that it does not depend on color.
struct NavButtonStyle: ButtonStyle {
    enum Mark { case below, leading }

    var role = NavRole.neutral
    var isSelected = false
    var mark = Mark.below

    func makeBody(configuration: Configuration) -> some View {
        NavSurface(configuration: configuration, role: role, isSelected: isSelected, mark: mark)
    }
}

private struct NavSurface: View {
    let configuration: ButtonStyleConfiguration
    let role: NavRole
    let isSelected: Bool
    let mark: NavButtonStyle.Mark

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.colorSchemeContrast) private var contrast

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: NavTheme.radius) }
    private var isActive: Bool { isEnabled && (isHovered || isFocused) }

    private var fill: Color {
        if isEnabled && configuration.isPressed { return (isSelected ? Color.accentColor : role.color).opacity(isSelected ? 0.3 : NavTheme.pressedOpacity) }
        if isSelected { return Color.accentColor.opacity(NavTheme.selectedOpacity + (isActive ? NavTheme.hoverOpacity : 0)) }
        return isActive ? role.color.opacity(NavTheme.hoverOpacity) : .clear
    }

    private var line: Color {
        if isSelected { return NavTheme.selectionText.opacity(contrast == .increased ? 1 : 0.55) }
        if isEnabled && isFocused { return NavTheme.selectionText }
        return isActive ? Color.primary.opacity(contrast == .increased ? 0.6 : 0.16) : .clear
    }

    var body: some View {
        configuration.label
            .foregroundStyle(isSelected ? NavTheme.selectionText : Color.primary)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(line, lineWidth: isFocused && isEnabled ? 2 : 1))
            .overlay(alignment: mark == .below ? .bottom : .leading) {
                if isSelected {
                    Capsule()
                        .fill(NavTheme.selectionText)
                        .frame(width: mark == .below ? 16 : 3, height: mark == .below ? 2.5 : 18)
                        .padding(mark == .below ? .bottom : .leading, 1.5)
                }
            }
            .contentShape(shape)
            .contentShape(.focusEffect, shape)
            .saturation(isEnabled ? 1 : 0)
            .opacity(isEnabled ? 1 : 0.38)
            .scaleEffect(configuration.isPressed && isEnabled && !reducesMotion ? 0.97 : 1)
            .animation(reducesMotion ? nil : NavTheme.animation, value: isActive)
            .animation(reducesMotion ? nil : NavTheme.animation, value: configuration.isPressed)
            .animation(reducesMotion ? nil : NavTheme.animation, value: isSelected)
            .onHover { isHovered = $0 }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A tab of the ribbon. `isOwner` marks the tab that the open screen belongs to, also while another tab is selected.
struct NavTabStyle: ButtonStyle {
    let isSelected: Bool
    let isOwner: Bool
    let namespace: Namespace.ID

    func makeBody(configuration: Configuration) -> some View {
        NavTabSurface(configuration: configuration, isSelected: isSelected, isOwner: isOwner, namespace: namespace)
    }
}

private struct NavTabSurface: View {
    let configuration: ButtonStyleConfiguration
    let isSelected: Bool
    let isOwner: Bool
    let namespace: Namespace.ID

    @State private var isHovered = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    private var fill: Color {
        if configuration.isPressed { return Color.primary.opacity(NavTheme.pressedOpacity) }
        return isHovered || isFocused ? Color.primary.opacity(NavTheme.hoverOpacity) : .clear
    }

    var body: some View {
        configuration.label
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background {
                if isSelected {
                    Capsule().fill(NavTheme.selectionFill).matchedGeometryEffect(id: "tab", in: namespace)
                }
            }
            .background(fill, in: Capsule())
            .overlay(alignment: .bottom) {
                if isOwner {
                    Capsule().fill(isSelected ? Color.white : NavTheme.selectionText).frame(width: 14, height: 2).padding(.bottom, 2)
                }
            }
            .overlay(Capsule().strokeBorder(isFocused ? (isSelected ? Color.white : NavTheme.selectionText) : .clear, lineWidth: 2))
            .brightness(isSelected && (isHovered || configuration.isPressed) ? -0.06 : 0)
            .contentShape(Capsule())
            .contentShape(.focusEffect, Capsule())
            .animation(reducesMotion ? nil : NavTheme.animation, value: isHovered)
            .animation(reducesMotion ? nil : NavTheme.animation, value: configuration.isPressed)
            .onHover { isHovered = $0 }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
