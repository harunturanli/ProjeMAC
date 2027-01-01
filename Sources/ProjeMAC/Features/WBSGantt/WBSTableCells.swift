import AppKit

/// Row with a light selection and a red tint for critical tasks, matching the rows of the Gantt.
final class TaskRowView: NSTableRowView {
    var isCriticalTask = false {
        didSet { if oldValue != isCriticalTask { needsDisplay = true } }
    }

    /// Keeps the text dark/light as usual instead of switching to white on a strong accent colour.
    override var isEmphasized: Bool {
        get { false }
        set {}
    }

    override func drawBackground(in dirtyRect: NSRect) {
        super.drawBackground(in: dirtyRect)
        guard isCriticalTask, !isSelected else { return }
        NSColor.systemRed.withAlphaComponent(0.13).setFill()
        bounds.fill(using: .sourceOver)
    }

    override func drawSelection(in dirtyRect: NSRect) {
        NSColor.controlAccentColor.withAlphaComponent(0.24).setFill()
        bounds.fill(using: .sourceOver)
    }
}

/// Text field that centres its single line vertically, also while it is being edited.
final class CenteredTextField: NSTextField {
    override class var cellClass: AnyClass? {
        get { CenteredTextFieldCell.self }
        set {}
    }
}

private final class CenteredTextFieldCell: NSTextFieldCell {
    private func centered(_ rect: NSRect) -> NSRect {
        let height = min(rect.height, cellSize(forBounds: rect).height)
        return NSRect(x: rect.minX, y: rect.minY + ((rect.height - height) / 2).rounded(), width: rect.width, height: height)
    }

    override func drawInterior(withFrame cellFrame: NSRect, in controlView: NSView) {
        super.drawInterior(withFrame: centered(cellFrame), in: controlView)
    }

    override func edit(withFrame rect: NSRect, in controlView: NSView, editor: NSText, delegate: Any?, event: NSEvent?) {
        super.edit(withFrame: centered(rect), in: controlView, editor: editor, delegate: delegate, event: event)
    }

    override func select(withFrame rect: NSRect, in controlView: NSView, editor: NSText, delegate: Any?, start: Int, length: Int) {
        super.select(withFrame: centered(rect), in: controlView, editor: editor, delegate: delegate, start: start, length: length)
    }
}
