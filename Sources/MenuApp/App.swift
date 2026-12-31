import AppKit
import Carbon
import SwiftUI
import ServiceManagement

@main
struct MenuApplication: App {
    @NSApplicationDelegateAdaptor(AppController.self) private var app

    init() {
        if CommandLine.arguments.contains("--remove-login") {
            if SMAppService.mainApp.status == .enabled || SMAppService.mainApp.status == .requiresApproval {
                try? SMAppService.mainApp.unregister()
            }
            exit(0)
        }
    }

    var body: some Scene {
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button(localized("设置…")) { app.show(app.hub.section) }
                        .keyboardShortcut(",", modifiers: .command)
                }
            }
    }
}

final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let hub = Hub()
    private lazy var beat = BeatPanel()
    private var window: NSWindow?
    private var menu: StatusMenu?
    private let instance = Instance()
    private let updatePanel = UpdatePanel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        #if DEBUG
            if CommandLine.arguments.contains("--light") { NSApp.appearance = NSAppearance(named: .aqua) }
            if CommandLine.arguments.contains("--dark") { NSApp.appearance = NSAppearance(named: .darkAqua) }
            if let index = CommandLine.arguments.firstIndex(of: "--snapshots"),
                CommandLine.arguments.count > index + 1
            {
                Snapshots.run(directory: CommandLine.arguments[index + 1])
                return
            }
        #endif
        guard instance.acquire() else {
            instance.activateOwner()
            NSApp.terminate(nil)
            return
        }
        hub.update.dismiss = { [weak self] in self?.updatePanel.close() }
        hub.update.present = { [weak self] result in
            guard let self else { return }
            updatePanel.show(result, update: hub.update, parent: window) { [weak self] in self?.show(.device) }
        }
        hub.update.showAfterRestart = { [weak self] in self?.window?.isVisible == true }
        hub.update.willRestart = { NSApp.terminate(nil) }
        hub.selectorVisible = { [weak self] in self?.beat.isVisible == true }
        hub.displayBlocked = { [weak self] in
            guard let self else { return }
            self.beat.showBlocked(self.hub.lastDelivery.message)
        }
        hub.displayBeat = { [weak self] state in
            guard let self else { return }
            self.beat.present(state, tint: self.hub.beatTint)
        }
        hub.openCalibration = { [weak self] in self?.show(.practice) }
        menu = StatusMenu(hub: hub) { [weak self] section in self?.show(section) }
        hub.start()
        // Opening from Finder must also work if the menu item is hidden.
        // A login launch stays in the menu bar without taking focus.
        let event = NSAppleEventManager.shared().currentAppleEvent
        let reason = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
        let background =
            reason == keyAELaunchedAsLogInItem || reason == keyAELaunchedAsServiceItem
            || CommandLine.arguments.contains("--background")
        if CommandLine.arguments.contains("--first-install") {
            show(.device)
        } else if !background || CommandLine.arguments.contains("--settings") {
            show(hub.section)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show(hub.section)
        return true
    }

    func show(_ section: Hub.Section) {
        menu?.dismiss()
        hub.section = section
        hub.practicing = section == .practice
        hub.editing = nil
        hub.shortcutIssue = nil
        if window == nil {
            let panel = NSWindow(
                contentRect: .zero,
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered, defer: false)
            panel.titleVisibility = .hidden
            panel.titlebarAppearsTransparent = true
            panel.isReleasedWhenClosed = false
            panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            panel.isMovableByWindowBackground = true
            panel.backgroundColor = .windowBackgroundColor
            panel.delegate = self
            hub.settingsWindow = panel
            let view = NSHostingView(
                rootView: SettingsView(hub: hub) { [weak panel] title, size in
                    guard let panel else { return }
                    panel.title = title
                    // Keep the title bar and tabs stationary as the pane changes.
                    var frame = panel.frame
                    frame.origin.y = frame.maxY - size.height
                    frame.size = size
                    let next = panel.constrainFrameRect(frame, to: panel.screen)
                    if panel.frame != next { panel.setFrame(next, display: true) }
                })
            view.safeAreaRegions = []
            panel.setContentSize(view.fittingSize)
            view.sizingOptions = []
            panel.contentView = view
            panel.center()
            panel.setFrameAutosaveName("SettingsFrame")
            window = panel
        }
        guard let window else { return }
        window.title = section.title
        // The menu is nonactivating. Bring only the requested settings window forward.
        // Never keep a floating level above the user's editor.
        if window.isMiniaturized { window.deminiaturize(nil) }
        if NSApp.isHidden { NSApp.unhide(nil) }
        window.orderFrontRegardless()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { [weak window] in
            guard let window, window.isVisible, !window.isKeyWindow else { return }
            NSApp.activate()
            window.orderFrontRegardless()
            window.makeKey()
        }
    }

    func windowDidResize(_ notification: Notification) { updatePanel.follow(window) }
    func windowDidChangeScreen(_ notification: Notification) { updatePanel.follow(window) }

    func windowDidBecomeKey(_ notification: Notification) {
        updatePanel.follow(window)
        hub.refresh()
        hub.setSettingsVisible(true)
        hub.checkShortcutAccess()
        hub.guideCalibration()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { hub.canCloseSettings() }

    func windowDidResignKey(_ notification: Notification) {
        hub.dictation.leaveTest()
        hub.cancelCalibration()
        hub.editing = nil
        hub.shortcutIssue = nil
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        hub.setSettingsVisible(window?.occlusionState.contains(.visible) == true)
    }

    func windowWillClose(_ notification: Notification) {
        updatePanel.close()
        hub.stopAccessCheck()
        hub.setSettingsVisible(false)
        hub.cancelSetup()
        hub.editing = nil
        hub.practicing = false
    }

    func applicationWillTerminate(_ notification: Notification) {
        menu?.stop()
        Focus.releaseTestKeys()
        Focus.releasePendingKeys()
        hub.stop()
    }
}
