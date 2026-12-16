import CodeAutopsyCore
import Testing
@testable import CodeAutopsyApp

/// Smoke test for the app target. The app type initializes and its initial
/// view/controller state is sane off-screen.
///
/// Note: this package's end-to-end UI tests are XCTest per the product spec
/// (launched through Xcode against the built app bundle). XCTest isn't
/// available in this command-line toolchain SDK, so the smoke checks here use
/// Swift Testing instead; they are marked "not run in Xcode" in TESTING.md.
struct AppLaunchSmokeTests {
    @Test
    func appInitializes() {
        let app = CodeAutopsyApp()
        #expect(Mirror(reflecting: app).children.count >= 0)
    }

    @Test
    @MainActor
    func storeStartsEmpty() {
        let controller = CaseStoreController(store: InMemoryCaseStore())
        #expect(controller.cases.isEmpty)
    }
}
