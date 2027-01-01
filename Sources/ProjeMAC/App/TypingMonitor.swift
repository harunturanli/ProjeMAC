import AppKit
import SwiftUI

/// Text typed into a field that is not part of the project yet. Fields hand it over when the keyboard leaves
/// them; saving and closing have to ask for it.
@MainActor
final class PendingText {
    var commit: (() -> Void)?

    func finish() {
        let commit = commit
        self.commit = nil
        commit?()
    }
}

private struct PendingTextKey: EnvironmentKey {
    static let defaultValue: PendingText? = nil
}

extension EnvironmentValues {
    var pendingText: PendingText? {
        get { self[PendingTextKey.self] }
        set { self[PendingTextKey.self] = newValue }
    }
}

/// Knows the text view the user has typed something into since it got the keyboard.
@MainActor
final class TypingMonitor: NSObject {
    static let shared = TypingMonitor()
    private weak var typedIn: NSTextView?

    func start() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(didChange(_:)), name: NSText.didChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(didEnd(_:)), name: NSText.didEndEditingNotification, object: nil)
    }

    @objc private func didChange(_ note: Notification) { typedIn = note.object as? NSTextView }
    @objc private func didEnd(_ note: Notification) { typedIn = nil }

    /// The undo history of the text being typed, when there is something in it.
    private var textUndo: UndoManager? {
        guard let text = typedIn, text.window?.isKeyWindow == true, text.window?.firstResponder === text else { return nil }
        return text.undoManager
    }

    var isTyping: Bool { textUndo != nil }

    /// Undoes typing first; only then the last change of the project.
    func undo() {
        if let text = textUndo, text.canUndo { text.undo() } else { ProjectWindows.keyViewModel?.performUndo() }
    }

    func redo() {
        if let text = textUndo, text.canRedo { text.redo() } else { ProjectWindows.keyViewModel?.performRedo() }
    }
}
