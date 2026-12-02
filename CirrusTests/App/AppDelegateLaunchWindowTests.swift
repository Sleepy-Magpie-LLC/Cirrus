import Testing
@testable import Cirrus

/// Covers the rule that decides whether the main window shows at launch.
struct AppDelegateLaunchWindowTests {
    @Test func explicitFalseHidesWindowEvenWithNoProfiles() {
        #expect(AppDelegate.shouldShowWindowOnLaunch(setting: false, hasProfiles: false) == false)
        #expect(AppDelegate.shouldShowWindowOnLaunch(setting: false, hasProfiles: true) == false)
    }

    @Test func explicitTrueShowsWindow() {
        #expect(AppDelegate.shouldShowWindowOnLaunch(setting: true, hasProfiles: true) == true)
    }

    @Test func unsetShowsWindowOnlyOnFirstRun() {
        #expect(AppDelegate.shouldShowWindowOnLaunch(setting: nil, hasProfiles: false) == true)
        #expect(AppDelegate.shouldShowWindowOnLaunch(setting: nil, hasProfiles: true) == false)
    }
}
