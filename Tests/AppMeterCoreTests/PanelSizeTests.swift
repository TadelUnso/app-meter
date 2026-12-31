import Testing
@testable import AppMeterCore

@Suite("PanelSize")
struct PanelSizeTests {
    private static func rows(_ count: Int) -> [AppRow] {
        (0..<count).map { AppRow(id: "app\($0)", name: "App \($0)", appStore: nil, googlePlay: nil) }
    }

    @Test("small and medium hold three apps", arguments: [(0, 0, 0), (1, 1, 0), (3, 3, 0), (5, 3, 2)])
    func smallAndMedium(count: Int, shown: Int, hidden: Int) {
        for size in [PanelSize.small, .medium] {
            let fit = size.fit(Self.rows(count))
            #expect(fit.shown.count == shown)
            #expect(fit.hidden == hidden)
        }
    }

    @Test("large holds six apps", arguments: [(4, 4, 0), (6, 6, 0), (9, 6, 3)])
    func large(count: Int, shown: Int, hidden: Int) {
        let fit = PanelSize.large.fit(Self.rows(count))
        #expect(fit.shown.count == shown)
        #expect(fit.hidden == hidden)
    }

    @Test func fitKeepsTheGivenOrder() {
        let rows = Self.rows(9)
        #expect(PanelSize.large.fit(rows).shown == Array(rows.prefix(PanelSize.large.maxApps)))
    }

    /// Problem lines are what overfilled the medium tile: it keeps one, and
    /// says how many it dropped.
    @Test func mediumKeepsOneProblemAndCountsTheRest() {
        #expect(PanelSize.medium.visibleProblems([]) == [])
        #expect(PanelSize.medium.visibleProblems(["a"]) == ["a"])
        #expect(PanelSize.medium.visibleProblems(["a", "b", "c"]) == ["a (+2 more)"])
        #expect(PanelSize.small.visibleProblems(["a", "b", "c"]) == ["a (+2 more)"])
    }

    @Test func largeShowsEveryProblem() {
        #expect(PanelSize.large.visibleProblems(["a", "b"]) == ["a", "b"])
    }
}
