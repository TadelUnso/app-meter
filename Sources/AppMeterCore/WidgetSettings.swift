import Foundation

/// UserDefaults keys shared by the app shell and the views.
///
/// Key names and defaults only — no state. Secrets never live here:
/// the App Store Connect .p8 and the Google service account JSON go to the
/// Keychain, and only their non-secret companions (issuer id, key id, vendor
/// number) are stored as plain defaults.
public enum WidgetSettings {
    /// Minutes between polls. Both stores publish reports once a day, so a
    /// faster poll would only spend request quota to re-read the same figures.
    public static let refreshIntervalKey = "refreshIntervalMinutes"
    public static let defaultRefreshInterval: Double = 60

    /// App Store Connect, non-secret half. The private key itself is a Keychain
    /// item; these three only identify it.
    public static let ascIssuerIdKey = "ascIssuerId"
    public static let ascKeyIdKey = "ascKeyId"
    public static let ascVendorNumberKey = "ascVendorNumber"

    /// Google Play, non-secret half: the Cloud Storage bucket the console
    /// exports reports to. The service account JSON is a Keychain item.
    public static let googlePlayBucketKey = "googlePlayBucket"
}

/// Tells a changed refresh interval apart from every other UserDefaults write.
///
/// The app hears about all of them through one notification, and restarting
/// `FiguresModel` fires an immediate refresh against both stores — so only an
/// interval that actually moved may trigger one.
public struct RefreshIntervalWatcher {
    private var current: Double

    public init(initial: Double) {
        current = initial
    }

    /// True once per actual change, remembering the new value.
    public mutating func changed(to interval: Double) -> Bool {
        guard interval != current else { return false }
        current = interval
        return true
    }
}
