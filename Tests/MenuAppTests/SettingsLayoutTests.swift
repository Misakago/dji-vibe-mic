import AppKit
import RemoteCore
import SwiftUI
import Testing
@testable import MenuApp

@MainActor @Test func settingsFitWithoutScrollingAndStayStillWhileRecording() {
    let domain = "settings.layout." + UUID().uuidString
    let defaults = UserDefaults(suiteName: domain)!
    defer { defaults.removePersistentDomain(forName: domain) }
    defaults.set(true, forKey: "paused")
    let hub = Hub(defaults: defaults)

    func hasScrollView(_ view: NSView) -> Bool {
        view is NSScrollView || view.subviews.contains { hasScrollView($0) }
    }

    func measure() -> CGFloat {
        let view = NSHostingView(rootView: SettingsView(hub: hub))
        view.safeAreaRegions = []
        let size = view.fittingSize
        view.setFrameSize(size)
        view.layoutSubtreeIfNeeded()
        #expect(size.width == 480 && size.height > 0)
        #expect(!hasScrollView(view))
        return size.height
    }

    let paused = measure()
    hub.preference = .preferReceiver
    #expect(hub.showUSB && measure() > paused)
    hub.preference = .usb
    #expect(hub.showUSB && measure() >= paused)
    hub.section = .shortcuts
    let shortcuts = measure()
    hub.editing = .dictate
    #expect(measure() == shortcuts)
    hub.pendingModifier = Shortcut(63)
    #expect(measure() == shortcuts)
    hub.pendingModifier = nil
    hub.shortcutIssue = "Invalid shortcut"
    #expect(measure() == shortcuts)
    hub.section = .device
    hub.preference = .automatic
    #expect(measure() == paused)
}
