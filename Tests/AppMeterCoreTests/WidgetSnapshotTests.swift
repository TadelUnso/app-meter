import Foundation
import Testing
@testable import AppMeterCore

@Suite("WidgetSnapshot")
struct WidgetSnapshotTests {
    private static let rows = [
        AppRow(
            id: "com.demo.a", name: "A",
            appStore: AppFigures(id: "com.demo.a", name: "A", store: .appStore, lifetime: 10, today: 2,
                                 asOf: Date(timeIntervalSince1970: 1_699_900_000)),
            googlePlay: nil
        ),
        AppRow(
            id: "com.demo.b", name: "com.demo.b",
            appStore: nil,
            googlePlay: AppFigures(id: "com.demo.b", name: "com.demo.b", store: .googlePlay, lifetime: 5, today: 0,
                                   asOf: nil)
        ),
    ]

    private static func tempURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("snapshot-\(UUID().uuidString).json")
    }

    @Test func roundTripsThroughTheFile() throws {
        let url = Self.tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let snapshot = WidgetSnapshot(
            rows: Self.rows,
            problems: ["Google Play: x"],
            isLoading: false,
            lastRefresh: Date(timeIntervalSince1970: 1_700_000_000)
        )
        try WidgetSnapshotStore.save(snapshot, to: url)
        #expect(WidgetSnapshotStore.load(from: url) == snapshot)
    }

    @Test func loadReturnsNilForMissingOrCorruptFile() throws {
        #expect(WidgetSnapshotStore.load(from: Self.tempURL()) == nil)
        let url = Self.tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{".utf8).write(to: url)
        #expect(WidgetSnapshotStore.load(from: url) == nil)
    }

    @Test func saveThrowsWithoutAContainer() {
        let snapshot = WidgetSnapshot(rows: [], problems: [], isLoading: false, lastRefresh: nil)
        #expect(throws: (any Error).self) { try WidgetSnapshotStore.save(snapshot, to: nil) }
    }

    @Test func launchStateIsNotWorthPublishing() {
        #expect(!WidgetSnapshot(rows: [], problems: [], isLoading: true, lastRefresh: nil).isWorthPublishing)
    }

    @Test func emptyAfterFirstRefreshIsWorthPublishing() {
        #expect(WidgetSnapshot(rows: [], problems: [], isLoading: false, lastRefresh: nil).isWorthPublishing)
    }

    @Test func rowsWhileLoadingAreWorthPublishing() {
        let snapshot = WidgetSnapshot(rows: [Self.rows[0]], problems: [], isLoading: true, lastRefresh: nil)
        #expect(snapshot.isWorthPublishing)
    }
}

@Suite("FiguresModel seeding")
struct FiguresModelSeedingTests {
    /// A launch whose first refresh fails must not blank the widget: the model
    /// starts from the last snapshot, and per-store failure isolation then
    /// keeps each store's figures until that store answers again.
    @MainActor @Test func seedingRestoresTheLastSnapshotsFigures() {
        let day = Date(timeIntervalSince1970: 1_699_900_000)
        let rows = [
            AppRow(
                id: "com.demo.a", name: "A",
                appStore: AppFigures(id: "com.demo.a", name: "A", store: .appStore, lifetime: 10, today: 2, asOf: day),
                googlePlay: AppFigures(id: "com.demo.a", name: "com.demo.a", store: .googlePlay, lifetime: 7, today: 1, asOf: nil)
            ),
            AppRow(
                id: "com.demo.b", name: "com.demo.b",
                appStore: nil,
                googlePlay: AppFigures(id: "com.demo.b", name: "com.demo.b", store: .googlePlay, lifetime: 5, today: 0, asOf: day)
            ),
        ]
        let refreshed = Date(timeIntervalSince1970: 1_700_000_000)
        let model = FiguresModel()
        model.seed(from: WidgetSnapshot(rows: rows, problems: ["old"], isLoading: false, lastRefresh: refreshed))
        #expect(model.rows == rows)
        #expect(model.lastRefresh == refreshed)
        // The old run's problems are not this run's.
        #expect(model.problems.isEmpty)
    }

    @Test func storeSplitRoundTripsThroughRows() {
        let rows = [
            AppRow(id: "x", name: "X",
                   appStore: AppFigures(id: "x", name: "X", store: .appStore, lifetime: 1, today: 0, asOf: nil),
                   googlePlay: AppFigures(id: "x", name: "x", store: .googlePlay, lifetime: 2, today: 0, asOf: nil)),
        ]
        #expect(FiguresModel.rows(FiguresModel.split(rows)) == rows)
    }
}

@Suite("WidgetSnapshot demo and reloads")
struct WidgetSnapshotDemoAndReloadTests {
    private static let row = AppRow(
        id: "x", name: "X",
        appStore: AppFigures(id: "x", name: "X", store: .appStore, lifetime: 1, today: 0, asOf: nil),
        googlePlay: nil
    )
    private static let t0 = Date(timeIntervalSince1970: 1_700_000_000)

    /// A file written before the flag existed still loads, as not-demo.
    @Test func snapshotWithoutTheDemoFlagDecodesAsReal() throws {
        let json = #"{"rows":[],"problems":[],"isLoading":false}"#
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("old-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(json.utf8).write(to: url)
        #expect(WidgetSnapshotStore.load(from: url)?.isDemo == false)
    }

    /// Screenshot figures must not survive into the next real run.
    @MainActor @Test func seedingIgnoresADemoSnapshot() {
        let model = FiguresModel()
        model.seed(from: WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0, isDemo: true))
        #expect(model.rows.isEmpty)
        #expect(model.lastRefresh == nil)
    }

    @Test func firstSnapshotReloads() {
        let s = WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0)
        #expect(s.needsReload(after: nil, lastReload: nil, now: Self.t0))
    }

    @Test func changedFiguresReloadAtOnce() {
        let old = WidgetSnapshot(rows: [], problems: [], isLoading: false, lastRefresh: Self.t0)
        let new = WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0 + 60)
        #expect(new.needsReload(after: old, lastReload: Self.t0, now: Self.t0 + 60))
    }

    @Test func changedProblemsReloadAtOnce() {
        let old = WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0)
        let new = WidgetSnapshot(rows: [Self.row], problems: ["x"], isLoading: false, lastRefresh: Self.t0)
        #expect(new.needsReload(after: old, lastReload: Self.t0, now: Self.t0 + 60))
    }

    /// Only the refresh time moved: the widget's own hourly timeline re-reads
    /// the file anyway, so a reload is spent at most once an hour.
    @Test func aNewRefreshTimeAloneReloadsAtMostHourly() {
        let old = WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0)
        let new = WidgetSnapshot(rows: [Self.row], problems: [], isLoading: false, lastRefresh: Self.t0 + 900)
        #expect(!new.needsReload(after: old, lastReload: Self.t0, now: Self.t0 + 900))
        #expect(new.needsReload(after: old, lastReload: Self.t0, now: Self.t0 + 3600))
    }

    /// The app polls at most every 6 hours; a refresh twice that old means
    /// nobody is polling — the app is not running, or both stores keep failing.
    @Test func aRefreshOlderThanTwelveHoursIsStale() {
        let at = Date(timeIntervalSince1970: 1_700_000_000)
        let snapshot = WidgetSnapshot(rows: [], problems: [], isLoading: false, lastRefresh: at)
        #expect(!snapshot.isStale(now: at + 12 * 3600 - 1))
        #expect(snapshot.isStale(now: at + 12 * 3600))
    }

    @Test func aSnapshotNeverRefreshedIsNotStale() {
        let snapshot = WidgetSnapshot(rows: [], problems: [], isLoading: true, lastRefresh: nil)
        #expect(!snapshot.isStale(now: .now))
    }
}
