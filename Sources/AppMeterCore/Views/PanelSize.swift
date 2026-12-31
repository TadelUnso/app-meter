import Foundation

/// The widget families the panel is drawn in, and how much of it each holds.
///
/// A widget cannot scroll or grow, so apps past `maxApps` are not drawn at all
/// and the panel says how many were left out. Kept free of WidgetKit so the
/// rules can be tested without it.
public enum PanelSize: Equatable, Sendable {
    case small
    case medium
    case large

    public var maxApps: Int {
        switch self {
        case .small, .medium: 3
        case .large: 6
        }
    }

    /// The app count at which cards give way to one line per app. Medium has
    /// the height for a single row of two cards, so a third app needs lines.
    public var rowsFrom: Int {
        self == .medium ? 3 : 5
    }

    /// The multiplier fonts and spacing are drawn at. The panel's type was
    /// designed for a 520 pt window; every widget size is narrower.
    public var scale: Double {
        switch self {
        case .small, .medium: 0.8
        case .large: 0.9
        }
    }

    /// The problem lines to draw. Two of them under one app's figures were
    /// what overfilled the medium tile, so it and small keep the first and count
    /// the rest; large has the room for all of them.
    public func visibleProblems(_ problems: [String]) -> [String] {
        guard self != .large, problems.count > 1 else { return problems }
        return ["\(problems[0]) (+\(problems.count - 1) more)"]
    }

    /// The first `maxApps` rows, in the order given (the model sorts by name),
    /// and how many did not fit.
    public func fit(_ rows: [AppRow]) -> (shown: [AppRow], hidden: Int) {
        let shown = Array(rows.prefix(maxApps))
        return (shown, rows.count - shown.count)
    }
}
