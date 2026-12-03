import Foundation
import Testing
@testable import AppMeterCore

@Suite("App Store Connect apps")
struct AppStoreConnectAppsTests {
    /// The shape /v1/apps answers with, trimmed to the two fields asked for.
    private static let json = """
    {"data":[
      {"type":"apps","id":"6789246448","attributes":{"name":"Бюро Знахідок","bundleId":"com.biuroznakhidok.app"}},
      {"type":"apps","id":"111","attributes":{"name":"No Bundle","bundleId":null}}
    ]}
    """

    @Test func readsTheBundleIdAndNameOfEachApp() throws {
        let apps = try AppStoreConnectClient.appsResponse(from: Data(Self.json.utf8))
        #expect(apps["6789246448"] == AppStoreApp(bundleID: "com.biuroznakhidok.app", name: "Бюро Знахідок"))
    }

    /// An app without a bundle id cannot be paired with anything, so it is left
    /// out rather than entered under an empty key.
    @Test func skipsAnAppWithNoBundleId() throws {
        let apps = try AppStoreConnectClient.appsResponse(from: Data(Self.json.utf8))
        #expect(apps["111"] == nil)
        #expect(apps.count == 1)
    }
}

@Suite("App Store Connect error body")
struct AppStoreConnectErrorBodyTests {
    /// Apple's JSON:API error shape: the detail is what a person can read.
    @Test func readsTheDetailOfTheFirstError() {
        let body = """
        {
          "errors": [{
            "status": "500",
            "code": "UNEXPECTED_ERROR",
            "title": "An unexpected error occurred.",
            "detail": "An unexpected error occurred on the server side. If this issue continues, contact us."
          }]
        }
        """
        #expect(AppStoreConnectClient.errorMessage(from: Data(body.utf8))
            == "An unexpected error occurred on the server side. If this issue continues, contact us.")
    }

    @Test func fallsBackToTheTitleWithoutADetail() {
        let body = #"{"errors":[{"status":"500","title":"An unexpected error occurred."}]}"#
        #expect(AppStoreConnectClient.errorMessage(from: Data(body.utf8)) == "An unexpected error occurred.")
    }

    /// A body that is not Apple's JSON (a proxy's HTML page) is still shown, cut short.
    @Test func fallsBackToTheRawTextWhenItIsNotJSON() {
        let body = String(repeating: "x", count: 300)
        #expect(AppStoreConnectClient.errorMessage(from: Data(body.utf8)) == String(repeating: "x", count: 200))
    }
}
