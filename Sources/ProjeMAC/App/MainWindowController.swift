import ProjeMACCore
import SwiftUI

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
                        switch vm.activeView {
                        case .gantt, .trackingGantt:
                            SplitWBSGanttView(vm: vm)
                        case .resourceSheet:
                            ResourceSheetView(vm: vm)
                        }
                    }

                    if vm.inspectorOpen {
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
            // Hidden keyboard shortcut receivers for Cmd+K, Cmd+I, Cmd+L, Cmd+Z, Cmd+Shift+Z
            Group {
                Button("") { vm.commandPaletteOpen.toggle() }
                    .keyboardShortcut("k", modifiers: .command)
                Button("") { vm.inspectorOpen.toggle() }
                    .keyboardShortcut("i", modifiers: .command)
                Button("") { vm.linkWithPreviousTask() }
                    .keyboardShortcut("l", modifiers: .command)
                Button("") { vm.performUndo() }
                    .keyboardShortcut("z", modifiers: .command)
                Button("") { vm.performRedo() }
                    .keyboardShortcut("z", modifiers: [.command, .shift])
            }
            .opacity(0)
            .frame(width: 0, height: 0)
        )
    }
}
