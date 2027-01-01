import AppKit
import SwiftUI

/// What the small popup next to a button says.
struct TipText: Equatable {
    let title: String
    let detail: String?
    let keys: String?

    /// A shortcut at the end of the title, as in "Kes (⌘X)", is shown apart from it.
    init(_ title: String, _ detail: String? = nil) {
        self.detail = detail
        if title.hasSuffix(")"), let open = title.lastIndex(of: "(") {
            let inside = title[title.index(after: open)...].dropLast()
            if inside == "Tab" || inside.first.map({ "⌘⌃⌥⇧".contains($0) }) == true {
                self.title = title[..<open].trimmingCharacters(in: .whitespaces)
                keys = String(inside)
                return
            }
        }
        self.title = title
        keys = nil
    }
}

extension View {
    /// Shows a small popup while the pointer rests on the view; also on a disabled button.
    func tip(_ title: String, _ detail: String? = nil) -> some View {
        modifier(TipModifier(text: TipText(title, detail)))
    }
}

extension EnvironmentValues {
    /// Off for everything that lies under the command palette.
    @Entry var showsTips = true
}

private struct TipModifier: ViewModifier {
    let text: TipText
    @Environment(\.showsTips) private var showsTips

    func body(content: Content) -> some View {
        content
            .background(TipAnchor(text: showsTips ? text : nil))
            .accessibilityHint(text.detail ?? text.title)
    }
}

private struct TipAnchor: NSViewRepresentable {
    let text: TipText?

    func makeNSView(context: Context) -> TipAnchorView { TipAnchorView() }
    func updateNSView(_ view: TipAnchorView, context: Context) { view.text = text }
}

/// Lies behind the button and only watches the pointer.
final class TipAnchorView: NSView {
    var text: TipText? {
        didSet { if text != oldValue { TipController.shared.hide(for: self) } }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil
        ))
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func mouseEntered(with event: NSEvent) { TipController.shared.pointerEntered(self) }
    override func mouseExited(with event: NSEvent) { TipController.shared.hide(for: self) }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil { TipController.shared.hide(for: self) }
    }
}

/// Owns the one popup of the app.
@MainActor
final class TipController {
    static let shared = TipController()
    static let delay: TimeInterval = 0.5

    private(set) var panel: NSPanel?
    private weak var anchor: TipAnchorView?
    private var waiting: Task<Void, Never>?
    private var monitor: Any?
    private var lastShown = Date.distantPast

    private init() {
        for name in [NSWindow.didResignKeyNotification, NSWindow.willCloseNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { TipController.shared.hide() }
            }
        }
    }

    func pointerEntered(_ view: TipAnchorView) {
        hide()
        guard view.text != nil else { return }
        anchor = view
        // A click, a key or scrolling means that the user is already past reading
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .scrollWheel]) { event in
            MainActor.assumeIsolated { TipController.shared.hide() }
            return event
        }
        // From one button to the next there is no waiting
        let delay = Date().timeIntervalSince(lastShown) < 0.3 ? 0.05 : Self.delay
        waiting = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            if !Task.isCancelled { self?.show() }
        }
    }

    func hide(for view: TipAnchorView) {
        if anchor === view { hide() }
    }

    func hide() {
        waiting?.cancel()
        waiting = nil
        anchor = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard let panel else { return }
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
        self.panel = nil
        lastShown = Date()
    }

    private func show() {
        guard let anchor, let text = anchor.text, let window = anchor.window, window.isVisible else { return }
        let content = NSHostingView(rootView: TipView(text: text))
        let size = content.fittingSize
        let new = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        new.isReleasedWhenClosed = false
        new.ignoresMouseEvents = true
        new.isOpaque = false
        new.backgroundColor = .clear
        new.hasShadow = true
        new.animationBehavior = .none
        new.appearance = window.effectiveAppearance
        new.contentView = content
        let button = window.convertToScreen(anchor.convert(anchor.visibleRect, to: nil))
        new.setFrameOrigin(Self.origin(of: size, at: button, on: (window.screen ?? NSScreen.main)?.visibleFrame ?? button))
        window.addChildWindow(new, ordered: .above)
        panel = new
    }

    /// Centred below the button, or above it at the bottom of the screen, and never beyond the edges.
    static func origin(of size: NSSize, at button: NSRect, on screen: NSRect) -> NSPoint {
        let gap: CGFloat = 6, margin: CGFloat = 4
        let x = min(max(button.midX - size.width / 2, screen.minX + margin), max(screen.minX + margin, screen.maxX - size.width - margin))
        let below = button.minY - gap - size.height
        return NSPoint(x: x.rounded(), y: (below < screen.minY + margin ? button.maxY + gap : below).rounded())
    }
}

struct TipView: View {
    let text: TipText
    static let maxTextWidth: CGFloat = 240

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                line(text.title, NSFont.systemFont(ofSize: 12, weight: .semibold))
                if let keys = text.keys {
                    Text(keys)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.16), in: RoundedRectangle(cornerRadius: 4))
                        .fixedSize()
                }
            }
            if let detail = text.detail {
                line(detail, NSFont.systemFont(ofSize: 11)).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.secondary.opacity(0.3)))
    }

    /// As wide as the text on one line, at most `maxTextWidth`; longer texts wrap.
    private func line(_ string: String, _ font: NSFont) -> some View {
        let width = (string as NSString).size(withAttributes: [.font: font]).width.rounded(.up) + 2
        return Text(string)
            .font(Font(font))
            .frame(width: min(width, Self.maxTextWidth), alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
