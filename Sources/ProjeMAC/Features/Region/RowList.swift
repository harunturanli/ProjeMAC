import SwiftUI

/// Rows without column titles. `List` makes macOS 27 warn about a reentrant table as soon as the rows do not fit and
/// says that this will become a crash; `Table` looks and works the same and does not.
struct RowList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        Table(items) {
            TableColumn("", content: row)
        }
        .tableColumnHeaders(.hidden)
        .alternatingRowBackgrounds(.disabled)
    }
}
