import Foundation
import Testing
@testable import AppMeterCore

@Suite("Fmt")
struct FmtTests {
    private static let sep = Fmt.groupSeparator

    @Test("groups thousands", arguments: [
        (0, "0"),
        (7, "7"),
        (999, "999"),
        (1000, "1\(sep)000"),
        (1284, "1\(sep)284"),
        (214_900, "214\(sep)900"),
        (1_000_000, "1\(sep)000\(sep)000"),
    ])
    func installs(value: Int, expected: String) {
        #expect(Fmt.installs(value) == expected)
    }

    @Test("signs the daily change", arguments: [
        (1284, "+1\(sep)284"),
        (437, "+437"),
        (0, "—"),
        (-12, "-12"),
        (-1284, "-1\(sep)284"),
    ])
    func delta(value: Int, expected: String) {
        #expect(Fmt.delta(value) == expected)
    }

    @Test("keeps the telling part of a package name", arguments: [
        ("one.subnesio.app", "subnesio"),
        ("com.nomnommeter.app", "nomnommeter"),
        ("com.example.finder", "example.finder"),
        ("com.app", "app"),
        ("Finder", "Finder"),
        ("", ""),
    ])
    func appName(package: String, expected: String) {
        #expect(Fmt.appName(package: package) == expected)
    }

    /// Grouping is built from the magnitude precisely so this does not overflow.
    @Test func intMinDoesNotTrap() {
        #expect(Fmt.installs(Int.min).hasPrefix("-9"))
    }

    /// The separator has to be the narrow no-break space, not a plain space:
    /// a plain space lets a line break fall inside a number.
    @Test func separatorIsNonBreaking() {
        #expect(Fmt.groupSeparator == "\u{202F}")
    }

    /// Day and month, no year: the panel never shows a date more than a week old.
    /// The day is not zero-padded, so a single-digit day must read "3 Jul", not "03 Jul".
    @Test("writes the day short", arguments: [
        (30, "30 Jul"),
        (3, "3 Jul"),
    ])
    func daysAreWrittenShort(day: Int, expected: String) {
        var components = DateComponents()
        components.year = 2026
        components.month = 7
        components.day = day
        let date = SalesPeriods.calendar.date(from: components)!
        #expect(Fmt.day(date) == expected)
    }

    /// How long ago the stores were asked, in the shortest form that is still
    /// unambiguous. Minutes for the first hour, then hours.
    @Test func agesReadAsRoundedUnits() {
        let now = Date(timeIntervalSince1970: 10_000_000)
        #expect(Fmt.age(now.addingTimeInterval(-20), now: now) == "just now")
        #expect(Fmt.age(now.addingTimeInterval(-60), now: now) == "1 min ago")
        #expect(Fmt.age(now.addingTimeInterval(-25 * 60), now: now) == "25 min ago")
        #expect(Fmt.age(now.addingTimeInterval(-60 * 60), now: now) == "1 h ago")
        #expect(Fmt.age(now.addingTimeInterval(-5 * 60 * 60), now: now) == "5 h ago")
    }

    /// A clock that jumped backwards must not print a negative age.
    @Test func aFutureRefreshReadsAsJustNow() {
        let now = Date(timeIntervalSince1970: 10_000_000)
        #expect(Fmt.age(now.addingTimeInterval(120), now: now) == "just now")
    }
}
