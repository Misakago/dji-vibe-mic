import SwiftUI
import RemoteCore

/// Only active in the key settings window while the user is recording.
struct KeyRecorder: NSViewRepresentable {
    let hub: Hub
    let recording: TapAction?

    func makeCoordinator() -> Recorder { Recorder(hub: hub) }
    func makeNSView(context: Context) -> NSView { NSView() }
    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.update(recording, in: view)
    }
    static func dismantleNSView(_ view: NSView, coordinator: Recorder) { coordinator.stop() }

    struct Capture: Equatable {
        enum Outcome: Equatable {
            case ignore
            case wait(CGKeyCode, generation: Int)
            case save(Shortcut)
            case cancel
        }

        private(set) var candidate: CGKeyCode?
        private(set) var pendingKey: CGKeyCode?
        private var pendingGeneration: Int?
        private var nextGeneration = 0

        mutating func clear() {
            candidate = nil
            pendingKey = nil
            pendingGeneration = nil
        }

        mutating func handleKeyDown(keyCode: CGKeyCode, flags: CGEventFlags, isRepeat: Bool) -> Outcome {
            clear()
            guard !isRepeat else { return .ignore }
            if keyCode == 53, flags.intersection(Shortcut.mask).isEmpty {
                return .cancel
            }
            return .save(Shortcut(keyCode, flags))
        }

        mutating func handleFlagsChanged(keyCode: CGKeyCode, flags: CGEventFlags) -> Outcome {
            let active = flags.intersection(Shortcut.mask.union(.maskSecondaryFn))
            guard let modifier = Shortcut(keyCode).standalone else {
                clear()
                return .ignore
            }
            if active.contains(modifier) {
                if active == modifier {
                    candidate = keyCode
                    if pendingKey == keyCode {
                        // Second press started in time: suspend the single-tap timeout
                        // until this press either releases cleanly or is interrupted.
                        pendingGeneration = nil
                    } else {
                        pendingKey = nil
                        pendingGeneration = nil
                    }
                } else {
                    clear()
                }
                return .ignore
            }
            if candidate == keyCode, active.isEmpty {
                candidate = nil
                if pendingKey == keyCode {
                    pendingKey = nil
                    pendingGeneration = nil
                    return .save(Shortcut(keyCode, doubleTap: true))
                }
                nextGeneration += 1
                pendingKey = keyCode
                pendingGeneration = nextGeneration
                return .wait(keyCode, generation: nextGeneration)
            }
            clear()
            return .ignore
        }

        mutating func handleTimeout(generation: Int) -> Outcome {
            guard let key = pendingKey, pendingGeneration == generation else { return .ignore }
            clear()
            return .save(Shortcut(key))
        }
    }

    final class Recorder {
        static let doubleTapMilliseconds = 340
        private let hub: Hub
        private var local: Any?
        private var focusObserver: NSObjectProtocol?
        private var pendingTimer: DispatchWorkItem?
        private var capture = Capture()
        private var target: TapAction?
        init(hub: Hub) { self.hub = hub }

        private func cancelPending() {
            pendingTimer?.cancel()
            pendingTimer = nil
            capture.clear()
            if hub.pendingModifier != nil { hub.pendingModifier = nil }
        }

        func stop() {
            if let local { NSEvent.removeMonitor(local) }
            if let focusObserver { NotificationCenter.default.removeObserver(focusObserver) }
            local = nil
            focusObserver = nil
            target = nil
            cancelPending()
        }

        private func apply(_ outcome: Capture.Outcome, for gesture: TapAction, in view: NSView) {
            switch outcome {
            case .ignore:
                pendingTimer?.cancel()
                pendingTimer = nil
                hub.pendingModifier = capture.pendingKey.map { Shortcut($0) }
            case .wait(let key, let generation):
                pendingTimer?.cancel()
                hub.shortcutIssue = nil
                hub.pendingModifier = Shortcut(key)
                let work = DispatchWorkItem { [weak self, weak view] in
                    guard let self, let view, self.target == gesture, self.hub.editing == gesture,
                        view.window?.isKeyWindow == true
                    else { return }
                    self.pendingTimer = nil
                    let result = self.capture.handleTimeout(generation: generation)
                    self.apply(result, for: gesture, in: view)
                }
                pendingTimer = work
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + .milliseconds(Self.doubleTapMilliseconds), execute: work)
            case .save(let shortcut):
                pendingTimer?.cancel()
                pendingTimer = nil
                hub.pendingModifier = nil
                hub.save(shortcut, for: gesture)
            case .cancel:
                pendingTimer?.cancel()
                pendingTimer = nil
                hub.pendingModifier = nil
                hub.editing = nil
                hub.shortcutIssue = nil
            }
        }

        func update(_ gesture: TapAction?, in view: NSView) {
            guard gesture != target else { return }
            stop()
            guard let gesture else { return }
            target = gesture
            focusObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didResignKeyNotification, object: nil, queue: .main
            ) { [weak self, weak view] notification in
                let resigned = notification.object.map { ObjectIdentifier($0 as AnyObject) }
                MainActor.assumeIsolated {
                    guard let self, let window = view?.window, resigned == ObjectIdentifier(window) else { return }
                    self.cancelPending()
                }
            }
            local = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) {
                [weak self, weak view] event in
                guard let self, let view, let window = view.window, window.isKeyWindow, event.window == window,
                    self.hub.editing == gesture
                else { return event }
                let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
                let outcome: Capture.Outcome
                if event.type == .keyDown {
                    outcome = self.capture.handleKeyDown(
                        keyCode: event.keyCode, flags: flags, isRepeat: event.isARepeat)
                } else {
                    outcome = self.capture.handleFlagsChanged(keyCode: event.keyCode, flags: flags)
                }
                self.apply(outcome, for: gesture, in: view)
                return nil
            }
        }
    }
}
