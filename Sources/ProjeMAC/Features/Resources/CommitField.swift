import SwiftUI

/// Text field that reports its text when editing ends, and returns to `value` when that was not accepted.
struct CommitField: View {
    let title: String
    let value: String
    let onCommit: (String) -> Void
    @State private var draft: String
    @FocusState private var isFocused: Bool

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
            .onDisappear(perform: commit)
    }

    private func commit() {
        guard draft != value else { return }
        onCommit(draft)
        // An accepted text arrives as the new value in its usual form
        draft = value
    }
}
