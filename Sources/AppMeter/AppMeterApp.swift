import AppKit
import AppMeterCore
import ServiceManagement
import Sparkle
import SwiftUI

@main
struct AppMeterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// The only SwiftUI scene left. The menu bar item is an AppKit
    /// `NSStatusItem` built by the delegate instead of a `MenuBarExtra`,
    /// because `MenuBarExtra` gives its status item `.terminationOnRemoval`:
    /// when macOS declines to show the icon — a full menu bar, or the item
    /// landing on Control Center's blocked list — AppKit reads that as "the
    /// user threw the icon away" and quits the app. The app has to keep running
    /// to feed the desktop widget, so losing the icon must cost the menu, not
    /// the figures.
    var body: some Scene {
        Settings {
            SettingsView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let model = FiguresModel()
    private lazy var widgetSync = WidgetSync(model: model)
    private var intervalWatcher = RefreshIntervalWatcher(initial: AppDelegate.storedRefreshInterval)

    /// Sparkle updater. `startingUpdater: true` kicks off the background check
    /// on launch; the menu's "Check for Updates…" item drives it manually.
    let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // no Dock icon

        installStatusItem()
        enableLaunchAtLoginOnce()

        // Demo mode leaves lastRefresh nil on purpose; a seeded real refresh
        // time would put a freshness line under the fixture figures.
        if !FiguresModel.isDemo, let previous = WidgetSnapshotStore.load() {
            model.seed(from: previous)
        }
        model.start()
        widgetSync.start()

        if SalesDump.isEnabled {
            Task { await SalesDump.run() }
        }

        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.restartIfIntervalChanged() }
        }

        // A desktop widget cannot place itself: on a fresh install nothing
        // appears, and after the update from 0.1.2 the old panel simply
        // vanishes. Say once, in words that fit both, where the figures are.
        if !UserDefaults.standard.bool(forKey: Self.addWidgetHelpShownKey) {
            UserDefaults.standard.set(true, forKey: Self.addWidgetHelpShownKey)
            showAddWidgetHelp()
        }
    }

    /// Read the way `FiguresModel.start()` reads it, so the two agree on what
    /// "unchanged" means.
    private static var storedRefreshInterval: Double {
        UserDefaults.standard.object(forKey: WidgetSettings.refreshIntervalKey) as? Double
            ?? WidgetSettings.defaultRefreshInterval
    }

    /// Every UserDefaults write lands in the observer, and `start()` fires a
    /// refresh against both stores — so it runs only when the interval moved.
    private func restartIfIntervalChanged() {
        if intervalWatcher.changed(to: Self.storedRefreshInterval) {
            model.start()
        }
    }

    /// The widget's click target (`appmeter://menu`). macOS can decline to
    /// show the menu bar icon — a full menu bar is enough — and then a click on
    /// the widget is the only way left to Settings, updates or Quit.
    func application(_ application: NSApplication, open urls: [URL]) {
        if urls.contains(where: { $0.scheme == "appmeter" && $0.host == "menu" }) {
            showMenuAtCursor()
        }
    }

    /// The status item's menu, popped up where the user just clicked.
    ///
    /// A fresh `NSMenu` per invocation, not the status item's: AppKit tracks a
    /// menu that is currently open, and lending out the one already owned by
    /// the status item invites the two presentations to fight over it.
    private func showMenuAtCursor() {
        let menu = NSMenu()
        menu.delegate = self
        // An accessory app is never the active application, and an unactivated
        // menu swallows the first click that would otherwise pick an item.
        NSApp.activate(ignoringOtherApps: true)
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    private static let addWidgetHelpShownKey = "addWidgetHelpShown"
    private static let launchAtLoginDefaultAppliedKey = "launchAtLoginDefaultApplied"

    /// The widget only shows what this app fetches, so an app that does not
    /// come back after a restart leaves the widget frozen on old figures.
    /// Launch at login is therefore on by default — set once, so a user who
    /// turns it off in the menu keeps it off.
    private func enableLaunchAtLoginOnce() {
        guard !UserDefaults.standard.bool(forKey: Self.launchAtLoginDefaultAppliedKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.launchAtLoginDefaultAppliedKey)
        guard SMAppService.mainApp.status == .notRegistered else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("[login] default registration failed: %@", error.localizedDescription)
        }
    }

    @objc private func showAddWidgetHelp() {
        let alert = NSAlert()
        alert.messageText = "Add App Meter to your desktop"
        alert.informativeText = """
        App Meter shows its figures in a macOS desktop widget.

        Right-click an empty spot on the desktop, choose “Edit Widgets…”, \
        search for “App Meter” and drag it onto the desktop.

        Keep this app running: it fetches the figures the widget shows.
        """
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    /// A system symbol instead of a hand-drawn path: SF Symbols are hinted by
    /// Apple for the exact sizes they get drawn at, including menu bar scale,
    /// which a hand-drawn arc-plus-needle at 16pt could not reliably match —
    /// the two strokes had too little room to stay visually separate. Template
    /// rendering still lets macOS tint it for light/dark menu bars.
    ///
    /// `gauge.with.needle` is available from macOS 14.0 (per the SF Symbols
    /// catalog's own availability metadata), which is this package's declared
    /// floor, so no fallback symbol or nil-handling is needed.
    private static let menuBarIcon: NSImage = {
        let icon = NSImage(systemSymbolName: "gauge.with.needle", accessibilityDescription: "App Meter")!
        icon.isTemplate = true
        return icon
    }()

    /// The menu bar icon, built by hand rather than through `MenuBarExtra`.
    ///
    /// `behavior` is left at its default empty set on purpose: the two options
    /// AppKit offers are `.removalAllowed` and `.terminationOnRemoval`, and
    /// `MenuBarExtra` sets both. That is what made a hidden icon fatal — macOS
    /// asking the item to stop being visible is delivered as a removal, and the
    /// app then quits and the widget stops being fed. With no behavior
    /// flags the item is never treated as removable, so a menu bar that has no
    /// room for it costs the menu and nothing else.
    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = Self.menuBarIcon

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu

        statusItem = item
    }

}

/// The menu, rebuilt on every open.
///
/// Rebuilding rather than toggling stored items keeps it showing the real
/// state without owning it: the login registration and Sparkle's readiness
/// are read fresh from the thing that actually holds them.
extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        // Every item here has a target, which is all AppKit's automatic
        // enabling looks at — it would happily enable "Check for Updates…"
        // while Sparkle is busy. Owning the enabled state is the only way to
        // reflect `canCheckForUpdates`.
        menu.autoenablesItems = false

        menu.addItem(makeItem("App Meter v\(CoreInfo.version) — GitHub", #selector(openRepositoryPage)))
        menu.addItem(makeItem("Report an Issue", #selector(openIssuesPage)))
        menu.addItem(makeItem("Support on Ko-fi ☕", #selector(openKofi)))

        let updates = makeItem("Check for Updates…", #selector(checkForUpdates))
        updates.isEnabled = updaterController.updater.canCheckForUpdates
        menu.addItem(updates)

        menu.addItem(.separator())

        menu.addItem(makeItem("How to Add the Widget…", #selector(showAddWidgetHelp)))

        let login = makeItem("Launch at login", #selector(toggleLaunchAtLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())

        menu.addItem(makeItem("Settings…", #selector(openSettings), key: ","))
        menu.addItem(makeItem("Quit App Meter", #selector(quit), key: "q"))
    }

    private func makeItem(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func openRepositoryPage() {
        NSWorkspace.shared.open(UpdateChecker.repoPageURL)
    }

    @objc private func openIssuesPage() {
        NSWorkspace.shared.open(UpdateChecker.issuesPageURL)
    }

    @objc private func checkForUpdates() {
        updaterController.updater.checkForUpdates()
    }

    @objc private func openKofi() {
        NSWorkspace.shared.open(URL(string: "https://ko-fi.com/tadel_unso")!)
    }

    /// Registration only works from a real .app bundle; from a bare
    /// `swift run` binary register() throws, and the menu simply shows the
    /// unchanged status the next time it opens.
    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("[login] toggle failed: %@", error.localizedDescription)
        }
    }

    /// An accessory app has no active application to open a window in front of,
    /// so the settings window would open behind whatever the user was looking
    /// at unless the app is brought forward first.
    @objc private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
