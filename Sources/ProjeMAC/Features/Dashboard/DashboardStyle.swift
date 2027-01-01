import AppKit
import ProjeMACCore
import SwiftUI

/// Colors of the dashboard; light and dark are chosen separately and checked for color blindness and contrast.
enum DashboardColor {
    static let page = dynamic(0xF4F5F7, 0x1A1A1A)
    static let card = dynamic(0xFFFFFF, 0x242424)
    static let track = dynamic(0xE4E8EE, 0x3A3D42)
    static let grid = dynamic(0xE7E7E7, 0x383838)
    static let series = dynamic(0x257DE0, 0x338CED)
    static let seriesSoft = dynamic(0x9DC8F7, 0x1757AC)
    static let baseline = dynamic(0x8A8A8A, 0x9C9C9C)
    static let good = dynamic(0x0AAC23, 0x0AAC23)
    static let warning = dynamic(0xFBB315, 0xFBB315)
    static let critical = dynamic(0xDC3C3D, 0xDC3C3D)
    static let neutral = dynamic(0xA9AFB8, 0x6E747D)

    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        func color(_ hex: UInt32) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
        let pair = (light: color(light), dark: color(dark))
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? pair.dark : pair.light })
    }
}

extension DashboardSummary.Status {
    var color: Color {
        switch self {
        case .done: return DashboardColor.good
        case .active: return DashboardColor.series
        case .late: return DashboardColor.critical
        case .notStarted: return DashboardColor.neutral
        }
    }

    var icon: String {
        switch self {
        case .done: return "checkmark.circle.fill"
        case .active: return "play.circle.fill"
        case .late: return "exclamationmark.circle.fill"
        case .notStarted: return "circle.dashed"
        }
    }
}

enum DashboardText {
    static func percent(_ value: Double) -> String { NumberText.percent(value.rounded()) }
    /// "+3 gün", "−1,5 gün"; nil when nothing has moved
    static func days(_ minutes: Int, perDay: Int) -> String? {
        let days = (Double(minutes) / Double(perDay) * 10).rounded() / 10
        return days == 0 ? nil : L("\(days > 0 ? "+" : "−")\(NumberText.format(abs(days))) gün")
    }
}

struct DashboardCard<Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary) }
            }
            content
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DashboardColor.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.08)))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}

/// A horizontal bar on a track, with an optional mark for the expected value.
struct DashboardMeter: View {
    /// 0–1
    let value: Double
    var color: Color = DashboardColor.series
    var height: CGFloat = 8
    var mark: Double?

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(DashboardColor.track)
                if value > 0 {
                    Capsule().fill(color).frame(width: max(height, geo.size.width * min(1, value)))
                }
                if let mark {
                    Capsule().fill(Color.primary)
                        .frame(width: 3, height: height + 8)
                        .overlay(Capsule().stroke(DashboardColor.card, lineWidth: 1.5))
                        .offset(x: min(geo.size.width - 3, max(0, geo.size.width * mark - 1.5)))
                }
            }
            .frame(height: geo.size.height)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Opens a task in the Gantt view.
struct DashboardLink<Label: View>: View {
    let help: String
    let action: () -> Void
    @ViewBuilder let label: Label
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            label
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(Color.primary.opacity(isHovered ? 0.06 : 0), in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -6)
        .onHover { isHovered = $0 }
        .help(help)
    }
}
