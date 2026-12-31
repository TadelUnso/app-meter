import Foundation
import Testing
@testable import AppMeterCore

@Suite("LayoutMode")
struct LayoutModeTests {
    @Test("picks a mode for every count", arguments: [
        (0, LayoutMode.empty),
        (1, .single),
        (2, .grid),
        (3, .grid),
        (4, .grid),
        (5, .rows),
        (50, .rows),
    ])
    func mode(count: Int, expected: LayoutMode) {
        #expect(LayoutMode.mode(for: count, size: .large) == expected)
    }

    /// Medium has one row of cards; a third app must not fall off the tile.
    @Test func mediumSwitchesToRowsAtThreeApps() {
        #expect(LayoutMode.mode(for: 1, size: .medium) == .single)
        #expect(LayoutMode.mode(for: 2, size: .medium) == .grid)
        #expect(LayoutMode.mode(for: 3, size: .medium) == .rows)
    }

    /// A negative count cannot arrive from the config store, but the switch has
    /// to be total and the empty panel is the only sane answer.
    @Test func negativeCountIsEmpty() {
        #expect(LayoutMode.mode(for: -1, size: .medium) == .empty)
    }

    @Test func chunksSplitsEvenly() {
        #expect([1, 2, 3, 4].chunks(of: 2) == [[1, 2], [3, 4]])
    }

    @Test func chunksLeavesLastGroupShort() {
        #expect([1, 2, 3].chunks(of: 2) == [[1, 2], [3]])
    }

    @Test func chunksOfEmptyIsEmpty() {
        #expect([Int]().chunks(of: 2).isEmpty)
    }

    /// Guards the division: a zero size would otherwise make `stride` trap.
    @Test func chunksOfZeroIsEmpty() {
        #expect([1, 2, 3].chunks(of: 0).isEmpty)
    }

    private static func row(_ name: String) -> AppRow {
        AppRow(id: name, name: name, appStore: nil, googlePlay: nil)
    }

    private static func figures(store: Store, lifetime: Int, today: Int) -> AppFigures {
        AppFigures(
            id: "id",
            name: "name",
            store: store,
            lifetime: lifetime,
            today: today,
            asOf: Date(timeIntervalSince1970: 0)
        )
    }

    /// One app puts its own name in the title bar; anything else is the app's own
    /// name, which would be a lie about which figures are on screen.
    @Test func theTitleIsTheAppNameOnlyWhenThereIsOneApp() {
        #expect(LayoutMode.title(for: []) == "App Meter")
        #expect(LayoutMode.title(for: [Self.row("Бюро Знахідок")]) == "Бюро Знахідок")
        #expect(LayoutMode.title(for: [Self.row("One"), Self.row("Two")]) == "App Meter")
    }

    /// Adding two stores of one app is a real number. Adding up different apps is
    /// not, so the summary exists only for the single-app panel.
    @Test func theCombinedTotalIsOnlyForOneAppOnBothStores() {
        let both = AppRow(
            id: "com.example.app",
            name: "Finder",
            appStore: Self.figures(store: .appStore, lifetime: 15, today: 1),
            googlePlay: Self.figures(store: .googlePlay, lifetime: 9, today: 0)
        )
        #expect(LayoutMode.combinedTotal(for: [both]) == "24 together")

        let oneStore = AppRow(id: "a", name: "A", appStore: both.appStore, googlePlay: nil)
        #expect(LayoutMode.combinedTotal(for: [oneStore]) == nil)
        #expect(LayoutMode.combinedTotal(for: [both, both]) == nil)
        #expect(LayoutMode.combinedTotal(for: []) == nil)
    }
}
