import Foundation

/// Everything the WidgetKit extension needs to draw the panel.
///
/// The extension never touches the network or the Keychain: the app fetches,
/// writes one of these to the shared App Group container, and asks WidgetKit
/// to reload. The refresh date travels rather than pre-rendered text, so the
/// widget derives its "updated N ago" line from its own timeline dates and it
/// keeps moving while the app is idle or has quit.
public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public let rows: [AppRow]
    public let problems: [String]
    public let isLoading: Bool
    public let lastRefresh: Date?
    /// Written by an `APP_METER_DEMO=1` run. The fixture figures belong on a
    /// screenshot, never in the next real run's starting point.
    public let isDemo: Bool

    public init(rows: [AppRow], problems: [String], isLoading: Bool, lastRefresh: Date?, isDemo: Bool = false) {
        self.rows = rows
        self.problems = problems
        self.isLoading = isLoading
        self.lastRefresh = lastRefresh
        self.isDemo = isDemo
    }

    private enum CodingKeys: String, CodingKey {
        case rows, problems, isLoading, lastRefresh, isDemo
    }

    /// A file written before `isDemo` existed has no such key; it was real.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rows = try container.decode([AppRow].self, forKey: .rows)
        problems = try container.decode([String].self, forKey: .problems)
        isLoading = try container.decode(Bool.self, forKey: .isLoading)
        lastRefresh = try container.decodeIfPresent(Date.self, forKey: .lastRefresh)
        isDemo = try container.decodeIfPresent(Bool.self, forKey: .isDemo) ?? false
    }

    /// A launching app knows nothing yet. Writing that out would blank a widget
    /// that still holds the previous run's figures, labelled with their age.
    /// After the first refresh an empty answer is real — the app starts from
    /// the last snapshot (`FiguresModel.seed`), so it can only be empty when
    /// the credentials were removed — and does get written.
    public var isWorthPublishing: Bool {
        !(isLoading && rows.isEmpty)
    }

    /// Whether the figures have gone unrefreshed for long enough that nobody
    /// is polling any more. Twice the slowest interval Settings offers (6 h):
    /// past that the app is not running — a restart without launch at login —
    /// or both stores keep failing. The widget cannot fetch on its own, so it
    /// has to say so instead of quietly showing an ever-growing age.
    public func isStale(now: Date) -> Bool {
        guard let lastRefresh else { return false }
        return now.timeIntervalSince(lastRefresh) >= Self.staleAfter
    }

    static let staleAfter: TimeInterval = 12 * 3600

    /// Whether writing this snapshot is worth one of WidgetKit's rationed
    /// reloads. Anything the widget draws differently reloads at once. A move
    /// of the refresh time alone — every poll, so 96 a day at the 15-minute
    /// interval — reloads at most hourly: the widget's own timeline re-reads
    /// the file every hour, so the footer can only over-state the age, never
    /// pass stale figures off as fresh.
    public func needsReload(after previous: WidgetSnapshot?, lastReload: Date?, now: Date) -> Bool {
        guard let previous, let lastReload else { return true }
        if rows != previous.rows || problems != previous.problems
            || isLoading != previous.isLoading || isDemo != previous.isDemo {
            return true
        }
        return now.timeIntervalSince(lastReload) >= 3600
    }
}

/// The snapshot file in the App Group container both bundles can reach.
public enum WidgetSnapshotStore {
    /// Team-prefixed, which is what lets a Developer ID app use an App Group
    /// without a provisioning profile.
    public static let appGroup = "857G9GD9Z3.com.sbezbabnykh.app-meter"
    public static let widgetKind = "AppMeterWidget"

    public static var defaultURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent("snapshot.json")
    }

    public static func save(_ snapshot: WidgetSnapshot, to url: URL? = defaultURL) throws {
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        try encoder.encode(snapshot).write(to: url, options: .atomic)
    }

    public static func load(from url: URL? = defaultURL) -> WidgetSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }
}
