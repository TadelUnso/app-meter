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

    public init(rows: [AppRow], problems: [String], isLoading: Bool, lastRefresh: Date?) {
        self.rows = rows
        self.problems = problems
        self.isLoading = isLoading
        self.lastRefresh = lastRefresh
    }

    /// A launching app knows nothing yet. Writing that out would blank a widget
    /// that still holds the previous run's figures, labelled with their age.
    /// After the first refresh an empty answer is real — the app starts from
    /// the last snapshot (`FiguresModel.seed`), so it can only be empty when
    /// the credentials were removed — and does get written.
    public var isWorthPublishing: Bool {
        !(isLoading && rows.isEmpty)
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
