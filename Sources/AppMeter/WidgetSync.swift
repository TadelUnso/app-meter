import AppMeterCore
import Combine
import Foundation
import WidgetKit

/// Hands the model's state to the WidgetKit extension: writes the shared
/// snapshot and asks WidgetKit to redraw whenever something the widget shows
/// has changed.
@MainActor
final class WidgetSync {
    private let model: FiguresModel
    private var lastWritten: WidgetSnapshot?
    private var lastReload: Date?
    private var subscription: AnyCancellable?

    init(model: FiguresModel) {
        self.model = model
    }

    /// `refresh()` sets rows, problems, isLoading and lastRefresh one after
    /// another. The debounce lets them land together, so one refresh costs one
    /// file write and one of WidgetKit's rationed reloads instead of four.
    func start() {
        subscription = Publishers.CombineLatest4(model.$rows, model.$problems, model.$isLoading, model.$lastRefresh)
            // The main queue, not RunLoop.main: a run loop timer is not served
            // while the launch alert or the menu runs its modal loop, and the
            // first refresh would wait for the user to dismiss them.
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] rows, problems, isLoading, lastRefresh in
                MainActor.assumeIsolated {
                    self?.publish(WidgetSnapshot(
                        rows: rows,
                        problems: problems,
                        isLoading: isLoading,
                        lastRefresh: lastRefresh,
                        isDemo: FiguresModel.isDemo
                    ))
                }
            }
    }

    private func publish(_ snapshot: WidgetSnapshot) {
        guard snapshot.isWorthPublishing, snapshot != lastWritten else { return }
        do {
            try WidgetSnapshotStore.save(snapshot)
            let now = Date()
            if snapshot.needsReload(after: lastWritten, lastReload: lastReload, now: now) {
                WidgetCenter.shared.reloadTimelines(ofKind: WidgetSnapshotStore.widgetKind)
                lastReload = now
            }
            lastWritten = snapshot
        } catch {
            NSLog("App Meter: could not write the widget snapshot: \(error)")
        }
    }
}
