import SwiftUI

/// The panel as the WidgetKit extension draws it, from the snapshot the app
/// last wrote.
///
/// Everything here must survive WidgetKit's rendering: no AppKit views, no
/// hover, no button actions, no `TimelineView` — the widget is a picture,
/// redrawn once per timeline entry. `now` is that entry's date, which is what
/// keeps the "updated N ago" line moving after the app has stopped writing.
public struct PanelView: View {
    private let snapshot: WidgetSnapshot?
    private let size: PanelSize
    private let now: Date

    public init(snapshot: WidgetSnapshot?, size: PanelSize, now: Date) {
        self.snapshot = snapshot
        self.size = size
        self.now = now
    }

    private var scale: Double { size.scale }
    private var rows: [AppRow] { snapshot?.rows ?? [] }

    public var body: some View {
        if size == .small {
            SmallPanelView(snapshot: snapshot, now: now)
        } else {
            panel
        }
    }

    private var panel: some View {
        let fit = size.fit(rows)
        return VStack(alignment: .leading, spacing: 10 * scale) {
            Text(LayoutMode.title(for: rows))
                .font(Theme.title(scale: scale))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .truncationMode(.tail)

            // No snapshot yet means the app has never written one: it is
            // fetching, or not running — "Fetching…" covers both honestly.
            FiguresView(
                rows: fit.shown,
                problems: size.visibleProblems(snapshot?.problems ?? []),
                isLoading: snapshot?.isLoading ?? true,
                size: size
            )

            Spacer(minLength: 0)
            footer(hidden: fit.hidden)
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The combined total leading, the freshness trailing. The total is for one
    /// app only, so its place is free for the count of apps left out — which
    /// has no line of its own to spare on a medium tile showing a problem.
    @ViewBuilder
    private func footer(hidden: Int) -> some View {
        let leading = hidden > 0 ? "+\(hidden) more" : LayoutMode.combinedTotal(for: rows)
        let lastRefresh = snapshot?.lastRefresh
        if leading != nil || lastRefresh != nil {
            HStack(spacing: 8 * scale) {
                if let leading {
                    Text(leading)
                        .font(Theme.caption(scale: scale))
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if let lastRefresh {
                    let stale = snapshot?.isStale(now: now) == true
                    Text(stale ? "\(Fmt.age(lastRefresh, now: now)) · open App Meter" : Fmt.age(lastRefresh, now: now))
                        .font(Theme.caption(scale: scale))
                        .foregroundStyle(stale ? Theme.warning : Theme.dim)
                        .lineLimit(1)
                }
            }
        }
    }
}
