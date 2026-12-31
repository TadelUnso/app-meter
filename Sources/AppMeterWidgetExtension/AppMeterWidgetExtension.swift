import AppMeterCore
import SwiftUI
import WidgetKit

/// The extension never talks to the network or the Keychain: it renders the
/// last snapshot the app wrote to the App Group container.
struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, snapshot: WidgetSnapshotStore.load()))
    }

    /// One entry a minute for the next hour, so the "updated N ago" line keeps
    /// moving between the app's reloads — and after the app has quit.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date()
        let snapshot = WidgetSnapshotStore.load()
        let entries = (0..<60).map { minute in
            Entry(date: now.addingTimeInterval(Double(minute) * 60), snapshot: snapshot)
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(3600))))
    }
}

struct EntryView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        PanelView(snapshot: entry.snapshot, size: size, now: entry.date)
    }

    private var size: PanelSize {
        switch family {
        case .systemSmall: .small
        case .systemLarge: .large
        default: .medium
        }
    }
}

@main
struct AppMeterWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSnapshotStore.widgetKind, provider: Provider()) { entry in
            EntryView(entry: entry)
                // A click opens the app's menu: with the menu bar icon hidden
                // by macOS, the widget is the only way left into the app.
                .widgetURL(URL(string: "appmeter://menu"))
                // The palette is dark-only, so the panel is too, whatever the
                // system appearance.
                .containerBackground(Theme.panel, for: .widget)
                .environment(\.colorScheme, .dark)
        }
        .configurationDisplayName("App Meter")
        .description("Install counts from the App Store and Google Play.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        // The panel lays out its own inset, drawn for the full tile.
        .contentMarginsDisabled()
    }
}
