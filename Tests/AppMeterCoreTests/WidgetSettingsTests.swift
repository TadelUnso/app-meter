import Foundation
import Testing
@testable import AppMeterCore

@Suite("WidgetSettings")
struct WidgetSettingsTests {
    /// The app observes every UserDefaults write, and restarting the model
    /// fires a refresh against both stores — only a real change may do that.
    @Test func intervalWatcherReportsOnlyRealChanges() {
        var watcher = RefreshIntervalWatcher(initial: 60)
        let same = watcher.changed(to: 60)
        let moved = watcher.changed(to: 30)
        let repeated = watcher.changed(to: 30)
        #expect(!same)
        #expect(moved)
        #expect(!repeated)
    }
}
