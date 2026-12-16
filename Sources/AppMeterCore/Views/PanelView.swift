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
        let fit = size.fit(rows)
        VStack(alignment: .leading, spacing: 10 * scale) {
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
                scale: scale
            )

            if fit.hidden > 0 {
                Text("+\(fit.hidden) more")
                    .font(Theme.caption(scale: scale))
                    .foregroundStyle(Theme.dim)
            }

            Spacer(minLength: 0)
            footer
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The combined total leading, the freshness trailing — the same footer the
    /// desktop panel had.
    @ViewBuilder
    private var footer: some View {
        let combinedTotal = LayoutMode.combinedTotal(for: rows)
        let lastRefresh = snapshot?.lastRefresh
        if combinedTotal != nil || lastRefresh != nil {
            HStack(spacing: 8 * scale) {
                if let combinedTotal {
                    Text(combinedTotal)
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
