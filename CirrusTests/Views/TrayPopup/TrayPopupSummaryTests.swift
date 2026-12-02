import Testing
@testable import Cirrus

@MainActor
struct TrayPopupSummaryTests {
    @Test func noProfilesHasNoSummary() {
        #expect(TrayPopupView.summary(for: []) == nil)
    }

    @Test func runningTakesPriority() {
        let summary = TrayPopupView.summary(for: [.running, .failed, .success])
        #expect(summary?.text == "1 running")
        #expect(summary?.variant == .info)
    }

    @Test func failedShownWhenNothingRunning() {
        let summary = TrayPopupView.summary(for: [.failed, .failed, .success])
        #expect(summary?.text == "2 failed")
        #expect(summary?.variant == .destructive)
    }

    @Test func allSuccessShowsAllSynced() {
        let summary = TrayPopupView.summary(for: [.success, .success])
        #expect(summary?.text == "All synced")
        #expect(summary?.variant == .success)
    }

    @Test func mixedIdleHasNoSummary() {
        #expect(TrayPopupView.summary(for: [.success, .idle]) == nil)
    }
}
