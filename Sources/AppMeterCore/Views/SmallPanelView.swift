import SwiftUI

/// The small widget: a card per app with its name over its figures, each
/// store named by its logo because its written label would not fit.
struct SmallPanelView: View {
    let snapshot: WidgetSnapshot?
    let now: Date

    private let size = PanelSize.small
    private var scale: Double { size.scale }

    var body: some View {
        let fit = size.fit(snapshot?.rows ?? [])
        let problems = size.visibleProblems(snapshot?.problems ?? [])
        // A full tile has no line left for a problem, only for a sign of one.
        let isFull = fit.shown.count == size.maxApps

        VStack(alignment: .leading, spacing: 5 * scale) {
            if fit.shown.isEmpty, problems.isEmpty {
                Text(snapshot?.isLoading ?? true ? "Fetching install counts…" : "No apps yet — add your keys in Settings")
                    .font(Theme.caption(scale: scale))
                    .foregroundStyle(Theme.dim)
            }

            ForEach(fit.shown) { row in
                card(row)
            }

            if !isFull {
                ForEach(problems, id: \.self) { problem in
                    Text(problem)
                        .font(Theme.caption(scale: scale))
                        .foregroundStyle(Theme.danger)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)
            footer(hidden: fit.hidden, warns: isFull && !problems.isEmpty)
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func card(_ row: AppRow) -> some View {
        VStack(alignment: .leading, spacing: 2 * scale) {
            Text(row.name)
                .font(Theme.caption(scale: scale))
                .foregroundStyle(Theme.text)
                .lineLimit(1)

            HStack(spacing: 6 * scale) {
                if let appStore = row.appStore { figure(appStore) }
                if let googlePlay = row.googlePlay { figure(googlePlay) }
            }
        }
        // See `AppLine`: keeps the figures from shrinking to a smaller height.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 9 * scale)
        .padding(.vertical, 5 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8 * scale, style: .continuous)
                .fill(Theme.panel.opacity(0.55))
        )
    }

    private func figure(_ figures: AppFigures) -> some View {
        HStack(spacing: 4 * scale) {
            StoreMark(store: figures.store, size: 15 * scale)
            Text(Fmt.installs(figures.lifetime))
                .font(Theme.title(scale: scale * 1.45))
                .foregroundStyle(Theme.text)
                .minimumScaleFactor(0.3)
            Text(Fmt.delta(figures.today))
                .font(Theme.caption(scale: scale * 1.25))
                .foregroundStyle(figures.today > 0 ? Theme.accent : Theme.dim)
                .minimumScaleFactor(0.4)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func footer(hidden: Int, warns: Bool) -> some View {
        HStack(spacing: 4 * scale) {
            if hidden > 0 {
                Text("+\(hidden) more")
            }
            Spacer(minLength: 0)
            if warns {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.danger)
            }
            if let lastRefresh = snapshot?.lastRefresh {
                Text(Fmt.age(lastRefresh, now: now))
                    .foregroundStyle(snapshot?.isStale(now: now) == true ? Theme.warning : Theme.dim)
            }
        }
        .font(Theme.caption(scale: scale))
        .foregroundStyle(Theme.dim)
        .lineLimit(1)
    }
}
