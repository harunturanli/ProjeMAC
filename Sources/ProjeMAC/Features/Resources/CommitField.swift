import SwiftUI

/// Text field that reports its text when editing ends, and returns to `value` when that was not accepted.
struct CommitField: View {
    let title: String
    let value: String
    let onCommit: (String) -> Void
    @State private var draft: String
    @FocusState private var isFocused: Bool
    @Environment(\.pendingText) private var pending

    init(_ title: String, value: String, onCommit: @escaping (String) -> Void) {
        self.title = title
        self.value = value
        self.onCommit = onCommit
        _draft = State(initialValue: value)
    }

    var body: some View {
        TextField(title, text: $draft)
            .labelsHidden()
            .focused($isFocused)
            .onSubmit(commit)
            .onChange(of: isFocused) { _, focused in if !focused { commit() } }
            .onChange(of: value) { _, new in draft = new }
            .onChange(of: draft) { _, new in pending?.commit = new == value ? nil : { onCommit(new) } }
            .onDisappear(perform: commit)
    }

    private func commit() {
        guard draft != value else { return }
        pending?.commit = nil
        onCommit(draft)
        // An accepted text arrives as the new value in its usual form
        draft = value
    }
}

/// The same for text of several lines.
struct CommitEditor: View {
    let value: String
    let onCommit: (String) -> Void
    @State private var draft: String
    @FocusState private var isFocused: Bool
    @Environment(\.pendingText) private var pending

    init(value: String, onCommit: @escaping (String) -> Void) {
        self.value = value
        self.onCommit = onCommit
        _draft = State(initialValue: value)
    }

    var body: some View {
        TextEditor(text: $draft)
            .focused($isFocused)
            .onChange(of: isFocused) { _, focused in if !focused { commit() } }
            .onChange(of: value) { _, new in draft = new }
            .onChange(of: draft) { _, new in pending?.commit = new == value ? nil : { onCommit(new) } }
            .onDisappear(perform: commit)
    }

    private func commit() {
        guard draft != value else { return }
        pending?.commit = nil
        onCommit(draft)
    }
}
