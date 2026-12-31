import Foundation

/// How the panel arranges itself for a given number of apps.
///
/// Deliberately a pure function of the count and the widget size: the layout must
/// not depend on whether the figures have arrived yet, or the panel would
/// reshuffle itself on every refresh.
public enum LayoutMode: Equatable {
    /// Nothing configured. The panel explains itself instead of showing zeroes.
    case empty
    /// One app, one card per store, figures as large as they go.
    case single
    /// A few apps, one card each in a 2-column grid.
    case grid
    /// `PanelSize.rowsFrom` or more: a row per app, two figure columns.
    case rows

    /// Cards per row in `.grid`. One number so the view and its tests cannot
    /// disagree about it.
    public static let gridColumns = 2

    public static func mode(for count: Int, size: PanelSize) -> LayoutMode {
        switch count {
        case ..<1: .empty
        case 1: .single
        case 2..<size.rowsFrom: .grid
        default: .rows
        }
    }

    /// What the title bar says. One app names itself; a panel showing several
    /// names the panel, because no one of them speaks for the rest.
    public static func title(for rows: [AppRow]) -> String {
        rows.count == 1 ? rows[0].name : "App Meter"
    }

    /// The two stores' lifetime totals of one app, added up — or nil when there
    /// is nothing meaningful to add. Lives here rather than in the view because
    /// the footer that shows it is built beside the freshness line, a level
    /// above the layout that knows about rows.
    ///
    /// Lifetimes only. The day's movement is not summed here, because the two
    /// stores' `today` figures cover their own newest report day and those days
    /// are rarely the same one — the tiles say which day each figure is for,
    /// and a footer adding them under one label could not.
    public static func combinedTotal(for rows: [AppRow]) -> String? {
        guard rows.count == 1, let row = rows.first,
              row.appStore != nil, row.googlePlay != nil
        else { return nil }
        return "\(Fmt.installs(row.lifetime)) together"
    }
}

extension Array {
    /// Splits into fixed-size groups, the last one short if the count does not
    /// divide evenly. Used to build the grid's rows.
    func chunks(of size: Int) -> [[Element]] {
        guard size > 0 else { return [] }
        return stride(from: 0, to: count, by: size).map { start in
            Array(self[start..<Swift.min(start + size, count)])
        }
    }
}
