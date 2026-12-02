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
