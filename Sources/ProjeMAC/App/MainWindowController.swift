import ProjeMACCore
import SwiftUI

/// ProjectDocument is a class, so SwiftUI cannot see changes made inside it. This reports them to the
/// window's NSDocument, which then autosaves or warns before closing. It also tells the document about text
/// that is still being typed, so that saving and closing include it.
private struct DocumentEditedMarker: NSViewRepresentable {
    let vm: ProjectViewModel

    final class MarkerView: NSView, NSEditor {
        weak var vm: ProjectViewModel?
        private weak var editedDocument: NSDocument?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let center = NotificationCenter.default
            center.removeObserver(self)
            guard let window else { return }
            center.addObserver(self, selector: #selector(textDidChange(_:)), name: NSText.didChangeNotification, object: nil)
            center.addObserver(self, selector: #selector(textDidEnd(_:)), name: NSText.didEndEditingNotification, object: nil)
            ProjectWindows.register(vm, for: window)
            AppLifecycle.shared.adopt(window)
            vm?.onUserChange = { [weak self] in
                (self?.window?.windowController?.document as? NSDocument)?.updateChangeCount(.changeDone)
            }
        }

        // MARK: Text being typed

        @objc private func textDidChange(_ note: Notification) {
            guard let text = note.object as? NSTextView, text.window === window else { return }
            // SwiftUI fields report their text one turn later
            DispatchQueue.main.async { [weak self, weak text] in
                guard let self, self.editedDocument == nil, let text, self.window?.firstResponder === text,
                      self.editedTable != nil || self.vm?.pendingText.commit != nil,
                      let document = self.window?.windowController?.document as? NSDocument else { return }
                self.editedDocument = document
                document.objectDidBeginEditing(self)
                // Without this, closing would not save and so not ask for the text
                document.updateChangeCount(.changeDone)
            }
        }

        @objc private func textDidEnd(_ note: Notification) {
            guard let text = note.object as? NSTextView, text.window === window || text.window == nil else { return }
            endEditing()
        }

        private func endEditing() {
            editedDocument?.objectDidEndEditing(self)
            editedDocument = nil
        }

        /// The task table, while one of its cells is being edited
        private var editedTable: KeyboardWBSTableView? {
            guard let editor = window?.firstResponder as? NSTextView, editor.isFieldEditor, let field = editor.delegate as? NSView else { return nil }
            return field.enclosingScrollView?.documentView as? KeyboardWBSTableView
        }

        /// Takes over what is being typed and writes the project, so that the file is complete.
        func commitEditing() -> Bool {
            vm?.pendingText.finish()
            if let window, window.firstResponder is NSTextView { window.makeFirstResponder(editedTable) }
            endEditing()
            vm?.saveNow()
            return true
        }

        func commitEditing(withDelegate delegate: Any?, didCommit selector: Selector?, contextInfo: UnsafeMutableRawPointer?) {
            let done = commitEditing()
            guard let delegate = delegate as? NSObject, let selector, let method = delegate.method(for: selector) else { return }
            typealias Callback = @convention(c) (NSObject, Selector, AnyObject, Bool, UnsafeMutableRawPointer?) -> Void
            unsafeBitCast(method, to: Callback.self)(delegate, selector, self, done, contextInfo)
        }

        func commitEditingWithoutPresentingError() throws {
            _ = commitEditing()
        }

        func discardEditing() { endEditing() }
    }

    func makeNSView(context: Context) -> MarkerView {
        let view = MarkerView()
        view.vm = vm
        return view
    }

    func updateNSView(_ view: MarkerView, context: Context) {}
}

/// Finds the project shown in a window, for menu commands that are not part of the window's view tree.
@MainActor
enum ProjectWindows {
    private static let viewModels = NSMapTable<NSWindow, ProjectViewModel>.weakToWeakObjects()

    static func register(_ vm: ProjectViewModel?, for window: NSWindow) {
        viewModels.setObject(vm, forKey: window)
    }

    /// The windows that show a project, with what they show.
    static var all: [(window: NSWindow, vm: ProjectViewModel)] {
        NSApp.windows.compactMap { window in viewModels.object(forKey: window).map { (window, $0) } }
    }

    /// Nil while a sheet such as the save panel has the keyboard.
    static var keyViewModel: ProjectViewModel? {
        NSApp.keyWindow.flatMap { viewModels.object(forKey: $0) }
    }
}

/// Edit > Undo/Redo for the text being typed or the project in the front window. (FocusedValues stay empty here until a SwiftUI
/// control has the focus, which is not the case while the AppKit table is used.)
struct UndoCommands: Commands {
    /// Rebuilds the menus when it changes
    let language: AppLanguage

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button(L("Geri Al")) { TypingMonitor.shared.undo() }
                .keyboardShortcut("z", modifiers: .command)
            Button(L("Yinele")) { TypingMonitor.shared.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
        }
    }
}

struct MainWorkspaceShellView: View {
    @StateObject private var vm: ProjectViewModel
    @AppStorage(AppLanguage.storageKey) private var language: AppLanguage = .turkish

    init(document: ProjectDocument) {
        _vm = StateObject(wrappedValue: ProjectViewModel(document: document))
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                RibbonView(vm: vm)
                Divider()

                // Violation Banner (Cycle / Constraint Conflict)
                if let firstViolation = vm.violations.first {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(firstViolation.message)
                            .font(.caption)
                            .lineLimit(2)
                        Spacer()
                        if let fix = firstViolation.resolutions.first {
                            Button(fix.title) {
                                vm.applyResolution(fix)
                            }
                            .controlSize(.small)
                            .buttonStyle(.borderedProminent)
                            .tip(fix.title, L("Önerilen çözümü uygular; ⌘Z ile geri alınabilir"))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.14))
                    Divider()
                }

                // Main Content + Right Inspector
                HStack(spacing: 0) {
                    Group {
                        if vm.showsDashboard {
                            DashboardView(vm: vm)
                        } else {
                            switch vm.activeView {
                            case .gantt, .trackingGantt:
                                SplitWBSGanttView(vm: vm)
                            case .resourceSheet:
                                ResourceSheetView(vm: vm)
                            }
                        }
                    }

                    if vm.inspectorOpen && !vm.showsDashboard {
                        Divider()
                        InspectorView(vm: vm)
                    }
                }
            }
            .environment(\.showsTips, !vm.commandPaletteOpen)

            // Cmd+K Command Palette Modal
            if vm.commandPaletteOpen {
                CommandPaletteView(vm: vm)
            }

            // Toast Notification
            if let toast = vm.toastMessage {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.black.opacity(0.84))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(.bottom, 16)
                }
                .allowsHitTesting(false)
            }
        }
        // Builds everything anew in the other language, the AppKit table included
        .id(language)
        .background(
            // Hidden keyboard shortcut receivers for Cmd+K, Cmd+I, Cmd+L (undo/redo: see UndoCommands)
            Group {
                Button("") { vm.commandPaletteOpen.toggle() }
                    .keyboardShortcut("k", modifiers: .command)
                Button("") { vm.inspectorOpen.toggle() }
                    .keyboardShortcut("i", modifiers: .command)
                    .disabled(vm.showsDashboard)
                Button("") { vm.linkWithPreviousTask() }
                    .keyboardShortcut("l", modifiers: .command)
            }
            .opacity(0)
            .frame(width: 0, height: 0)
        )
        .background(DocumentEditedMarker(vm: vm))
        .environment(\.pendingText, vm.pendingText)
        .sheet(isPresented: $vm.projectSettingsOpen) { ProjectSettingsView(vm: vm).environment(\.locale, AppLanguage.current.locale) }
        .sheet(isPresented: $vm.customerInfoOpen) { CustomerInfoView(vm: vm).environment(\.locale, AppLanguage.current.locale) }
        .sheet(isPresented: $vm.calendarSettingsOpen) { CalendarSettingsView(vm: vm).environment(\.locale, AppLanguage.current.locale) }
        .environment(\.locale, AppLanguage.current.locale)
    }
}
