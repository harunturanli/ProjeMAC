import ProjeMACCore
import SwiftUI

/// ProjectDocument is a class, so SwiftUI cannot see changes made inside it. This reports them to the
/// window's NSDocument, which then autosaves or warns before closing.
private struct DocumentEditedMarker: NSViewRepresentable {
    let vm: ProjectViewModel

    final class MarkerView: NSView {
        weak var vm: ProjectViewModel?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            ProjectWindows.register(vm, for: window)
            vm?.onUserChange = { [weak self] in
                (self?.window?.windowController?.document as? NSDocument)?.updateChangeCount(.changeDone)
            }
        }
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

    /// Nil while a sheet such as the save panel has the keyboard.
    static var keyViewModel: ProjectViewModel? {
        NSApp.keyWindow.flatMap { viewModels.object(forKey: $0) }
    }
}

/// Edit > Undo/Redo for the project in the front window. (FocusedValues stay empty here until a SwiftUI
/// control has the focus, which is not the case while the AppKit table is used.)
struct UndoCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button("Geri Al") { ProjectWindows.keyViewModel?.performUndo() }
                .keyboardShortcut("z", modifiers: .command)
            Button("Yinele") { ProjectWindows.keyViewModel?.performRedo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])
        }
    }
}

struct MainWorkspaceShellView: View {
    @StateObject private var vm: ProjectViewModel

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
        .sheet(isPresented: $vm.projectSettingsOpen) { ProjectSettingsView(vm: vm) }
        .sheet(isPresented: $vm.customerInfoOpen) { CustomerInfoView(vm: vm) }
        .sheet(isPresented: $vm.calendarSettingsOpen) { CalendarSettingsView(vm: vm) }
    }
}
