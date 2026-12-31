@preconcurrency import ApplicationServices
import AppKit
import Carbon.HIToolbox
import RemoteCore

extension Shortcut {
    var keycaps: [String] {
        if standalone != nil {
            let label = [
                54: localized("右 ⌘"), 55: localized("左 ⌘"), 56: localized("左 ⇧"),
                58: localized("左 ⌥"), 59: localized("左 ⌃"),
                60: localized("右 ⇧"), 61: localized("右 ⌥"), 62: localized("右 ⌃"),
                63: "fn",
            ][key] ?? "fn"
            return [doubleTap ? "\(label) ×2" : label]
        }
        var caps: [String] = []
        if flags.contains(.maskControl) { caps.append("⌃") }
        if flags.contains(.maskAlternate) { caps.append("⌥") }
        if flags.contains(.maskShift) { caps.append("⇧") }
        if flags.contains(.maskCommand) { caps.append("⌘") }
        let symbols: [UInt16: String] = [
            36: "↩", 48: "⇥", 49: localized("空格"), 51: "⌫", 53: "Esc", 64: "F17", 71: "Clear", 76: "⌤",
            79: "F18", 80: "F19",
            90: "F20",
            96: "F5", 97: "F6", 98: "F7", 99: "F3", 100: "F8", 101: "F9", 103: "F11", 105: "F13", 106: "F16",
            107: "F14", 109: "F10", 111: "F12", 113: "F15", 114: "Help", 115: "↖", 116: "⇞", 117: "⌦",
            118: "F4", 119: "↘", 120: "F2", 121: "⇟", 122: "F1", 123: "←", 124: "→", 125: "↓", 126: "↑",
        ]
        return caps + [symbols[key] ?? translatedKey()]
    }

    /// VoiceOver should pronounce a shortcut even when its punctuation
    /// setting skips the modifier glyphs or the Return arrow.
    var spoken: String {
        if standalone != nil, doubleTap {
            return localized("连按两次 \(Shortcut(key).spoken)")
        }
        let names: [Character: String] = [
            "⌃": "Control", "⌥": "Option", "⇧": "Shift", "⌘": "Command", "↩": "Return", "⌤": "Enter",
            "⇥": "Tab", "⌫": "Delete", "⌦": localized("向前删除"), "↖": "Home", "↘": "End",
            "⇞": localized("上一页"), "⇟": localized("下一页"),
            "←": localized("向左"), "→": localized("向右"), "↓": localized("向下"),
            "↑": localized("向上"),
        ]
        return keycaps.map { cap in
            cap.map { names[$0] ?? String($0) }.joined()
        }.joined(separator: localized("，", comment: "Separator between spoken shortcut keys"))
    }

    private func translatedKey() -> String {
        let fallback = localized("键 \(String(key))")
        guard let input = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
            let raw = TISGetInputSourceProperty(input, kTISPropertyUnicodeKeyLayoutData)
        else { return fallback }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return fallback }
        let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        var state: UInt32 = 0
        var length = 0
        var result = [UniChar](repeating: 0, count: 8)
        let status = UCKeyTranslate(
            layout, key, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask), &state, result.count, &length, &result)
        guard status == noErr, length > 0 else { return fallback }
        return String(utf16CodeUnits: result, count: length).uppercased()
    }
}

/// This only holds object identities for one gesture. No value, selected text,
/// screen contents or clipboard is requested from any application.
struct Focus {
    let pid: pid_t
    let window: CGWindowID

    // Counts and elapsed time only. No key codes or mouse coordinates.
    let inputStamp: [UInt32]
    private static let interactions: [CGEventType] = [
        .leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .keyUp, .flagsChanged, .scrollWheel,
    ]
    static func activity() -> [UInt32] {
        interactions.map {
            CGEventSource.counterForEventType(.combinedSessionState, eventType: $0)
        }
    }

    // A button report may have been waiting behind a user interaction on
    // the main queue. Reject it even if both focus snapshots would match.
    static func quiet(since arrival: Int, now: Int, age: (CGEventType) -> TimeInterval) -> Bool {
        guard arrival >= 0, arrival <= now + 1, now - arrival < 170 else { return false }
        let elapsed = Double(max(0, now - arrival) + 1) / 1000
        return interactions.allSatisfy { age($0) > elapsed }
    }

    // Check permission at delivery as well as at the initial press.
    enum Access: Equatable {
        case denied, waitingForPost, allowed
    }

    static var access: Access {
        guard AXIsProcessTrusted() else { return .denied }
        return CGPreflightPostEventAccess() ? .allowed : .waitingForPost
    }

    static var authorized: Bool { access == .allowed }

    // Like a physical keyboard, leave field selection to the foreground app.
    // Only compare process and normal window IDs, ignoring floating overlays.
    static func foregroundWindow(pid: pid_t, windows: [[String: Any]]) -> CGWindowID? {
        let front = windows.first {
            $0[kCGWindowOwnerPID as String] as? pid_t == pid &&
            $0[kCGWindowLayer as String] as? Int == 0
        }
        return front?[kCGWindowNumber as String] as? CGWindowID
    }

    static func current(since arrival: Int? = nil,
                        blocked: (DeliveryStatus) -> Void) -> Focus? {
        let started = uptimeMS()
        guard authorized else { blocked(.denied); return nil }
        guard !IsSecureEventInputEnabled() else { blocked(.secure); return nil }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != getpid(), !app.isTerminated else { blocked(.window); return nil }
        guard CGEventSource.flagsState(.combinedSessionState)
            .intersection(Shortcut.mask.union(.maskSecondaryFn)).isEmpty else { blocked(.activity); return nil }
        let stamp = activity()
        if let arrival {
            guard started - arrival < 170 else { blocked(.expired); return nil }
            guard quiet(since: arrival, now: started, age: {
                CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
            }) else { blocked(.activity); return nil }
        }
        let pid = app.processIdentifier
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        let window = foregroundWindow(pid: pid, windows: list as? [[String: Any]] ?? [])
        guard stamp == activity() else { blocked(.activity); return nil }
        guard uptimeMS() - started < 100 else { blocked(.expired); return nil }
        guard let window, window != kCGNullWindowID,
              NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { blocked(.window); return nil }
        return Focus(pid: pid, window: window, inputStamp: stamp)
    }

    /// Construct the entire chord before posting anything, including releases.
    static func events(for shortcut: Shortcut) -> [CGEvent] {
        guard let source = CGEventSource(stateID: .privateState) else { return [] }
        var sequence: [CGEvent] = []
        for step in shortcut.strokes {
            guard
                let event = CGEvent(
                    keyboardEventSource: source, virtualKey: step.key,
                    keyDown: step.pressed)
            else { return [] }
            if step.modifier { event.type = .flagsChanged }
            event.flags = step.flags
            sequence.append(event)
        }
        return sequence
    }

    // Only for the explicit diagnostic. Separate down and up in time so
    // clients sampling key state can observe the press. Always release the
    // chord, even if the test task is cancelled or the app quits.
    private static var testReleases: [CGEvent] = []
    static func releaseTestKeys() {
        let releases = testReleases
        testReleases = []
        for event in releases {
            event.timestamp = mach_absolute_time()
            event.post(tap: .cghidEventTap)
        }
    }

    // Track in-flight double-tap modifier playback so a modifier press is
    // always released even on cancellation or shutdown, and never overlaps.
    static let doubleTapDelays = (firstUp: 28, secondDown: 120, secondUp: 148)
    static let doubleTapSecondDownLimit = doubleTapDelays.secondDown + 100
    private static var pendingGeneration: UInt64 = 0
    private static var pendingRelease: CGEvent?
    private static var pendingPost: (@MainActor (CGEvent) -> Void)?
    private static var pendingCompletion: (@MainActor (DeliveryStatus) -> Void)?
    private static var pendingDoubleTap: Task<Void, Never>?

    struct Playback {
        var now: @MainActor () -> Int = uptimeMS
        var sleep: @MainActor (Int) async -> Void = { milliseconds in
            if milliseconds > 0 { try? await Task.sleep(for: .milliseconds(milliseconds)) }
        }
        var current: @MainActor ((DeliveryStatus) -> Void) -> Focus? = { Focus.current(blocked: $0) }
        var authorized: @MainActor () -> Bool = { Focus.authorized }
        var secureInput: @MainActor () -> Bool = { IsSecureEventInputEnabled() }
        var activity: @MainActor () -> [UInt32] = { Focus.activity() }
        var frontmostPID: @MainActor () -> pid_t? = { NSWorkspace.shared.frontmostApplication?.processIdentifier }
        var modifiersEmpty: @MainActor () -> Bool = {
            CGEventSource.flagsState(.combinedSessionState)
                .intersection(Shortcut.mask.union(.maskSecondaryFn)).isEmpty
        }
        var foregroundWindow: @MainActor (pid_t) -> CGWindowID? = { pid in
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            return Focus.foregroundWindow(pid: pid, windows: list as? [[String: Any]] ?? [])
        }
        var post: @MainActor (CGEvent) -> Void = { event in
            event.timestamp = mach_absolute_time()
            event.post(tap: .cghidEventTap)
        }

        static let live = Playback()
    }

    private static func postRelease(_ event: CGEvent, using post: (@MainActor (CGEvent) -> Void)?) {
        if let post {
            post(event)
        } else {
            event.timestamp = mach_absolute_time()
            event.post(tap: .cghidEventTap)
        }
    }

    private static func finishDoubleTap(id: UInt64, status: DeliveryStatus) {
        guard pendingGeneration == id else { return }
        let release = pendingRelease
        let post = pendingPost
        let completion = pendingCompletion
        pendingDoubleTap = nil
        pendingRelease = nil
        pendingPost = nil
        pendingCompletion = nil
        if let release { postRelease(release, using: post) }
        completion?(status)
    }

    static func releasePendingKeys() {
        guard pendingDoubleTap != nil || pendingRelease != nil || pendingCompletion != nil else { return }
        pendingGeneration &+= 1
        let task = pendingDoubleTap
        let release = pendingRelease
        let post = pendingPost
        let completion = pendingCompletion
        pendingDoubleTap = nil
        pendingRelease = nil
        pendingPost = nil
        pendingCompletion = nil
        task?.cancel()
        if let release { postRelease(release, using: post) }
        completion?(.interrupted)
    }

    private static func secondTapBlockReason(
        pid: pid_t, window: CGWindowID, baseStamp: [UInt32], playback: Playback
    ) -> DeliveryStatus? {
        guard playback.authorized() else { return .denied }
        guard !playback.secureInput() else { return .secure }
        guard playback.frontmostPID() == pid else { return .window }
        guard playback.modifiersEmpty() else { return .activity }
        guard allowsSecondTap(initial: baseStamp, current: playback.activity()) else { return .activity }
        guard playback.foregroundWindow(pid) == window else { return .window }
        return nil
    }

    /// Verify no unrelated input occurred between the first and second tap.
    /// Our own first down/up pair can advance flagsChanged by at most 2.
    static func allowsSecondTap(initial: [UInt32], current: [UInt32]) -> Bool {
        guard initial.count == interactions.count, current.count == interactions.count else { return false }
        for (index, eventType) in interactions.enumerated() {
            if eventType == .flagsChanged {
                if current[index] &- initial[index] > 2 { return false }
            } else if current[index] != initial[index] {
                return false
            }
        }
        return true
    }

    /// Only the settings window can initiate this test. Never target an editor.
    static func postTest(_ shortcut: Shortcut, in window: NSWindow?) -> Bool {
        guard DictationCheck.canAutomate(shortcut), authorized else { return false }
        let sequence = events(for: shortcut)
        guard testReleases.isEmpty, let keyUp = sequence.firstIndex(where: { $0.type == .keyUp }),
              NSApp.isActive, window?.isKeyWindow == true,
              NSWorkspace.shared.frontmostApplication?.processIdentifier == getpid(),
              !IsSecureEventInputEnabled(),
              CGEventSource.flagsState(.combinedSessionState).intersection(Shortcut.mask.union(.maskSecondaryFn)).isEmpty
        else { return false }
        testReleases = Array(sequence[keyUp...])
        for event in sequence[..<keyUp] { event.post(tap: .cghidEventTap) }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(45))
            releaseTestKeys()
        }
        return true
    }

    func blockedReason(at end: Focus) -> DeliveryStatus? {
        guard pid == end.pid, window == end.window else { return .window }
        return inputStamp == end.inputStamp ? nil : .activity
    }

    func send(
        _ shortcut: Shortcut,
        playback: Playback = .live,
        completion: (@MainActor (DeliveryStatus) -> Void)? = nil
    ) {
        let started = playback.now()
        var failure = DeliveryStatus.window
        guard let end = playback.current({ failure = $0 }) else { completion?(failure); return }
        if let reason = blockedReason(at: end) { completion?(reason); return }
        let sequence = Self.events(for: shortcut)
        guard !sequence.isEmpty, playback.authorized() else { completion?(.denied); return }
        guard !playback.secureInput() else { completion?(.secure); return }
        guard playback.activity() == inputStamp else { completion?(.activity); return }
        guard playback.frontmostPID() == pid else { completion?(.window); return }
        guard playback.now() - started < 100 else { completion?(.expired); return }
        if shortcut.standalone != nil, shortcut.doubleTap, sequence.count == 4 {
            guard Self.pendingDoubleTap == nil else { completion?(.activity); return }
            let baseStamp = playback.activity()
            let (down1, up1, down2, up2) = (sequence[0], sequence[1], sequence[2], sequence[3])
            let targetPID = pid
            let targetWindow = window
            Self.pendingGeneration &+= 1
            let id = Self.pendingGeneration
            Self.pendingRelease = up1
            Self.pendingPost = playback.post
            Self.pendingCompletion = completion
            let firstPostedAt = playback.now()
            playback.post(down1)
            guard Self.pendingGeneration == id else { return }
            Self.pendingDoubleTap = Task { @MainActor in
                await playback.sleep(Self.doubleTapDelays.firstUp)
                // Always release the first press even if focus changed or cancelled.
                if Self.pendingGeneration == id, Self.pendingRelease === up1 {
                    Self.pendingRelease = nil
                    playback.post(up1)
                }
                guard Self.pendingGeneration == id else { return }
                guard !Task.isCancelled else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                let afterFirstUp = playback.now() - firstPostedAt
                guard afterFirstUp >= 0, afterFirstUp < Self.doubleTapSecondDownLimit else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                let gap = max(0, firstPostedAt + Self.doubleTapDelays.secondDown - playback.now())
                await playback.sleep(gap)
                guard Self.pendingGeneration == id else { return }
                guard !Task.isCancelled else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                let beforeSecondDown = playback.now() - firstPostedAt
                guard beforeSecondDown >= 0, beforeSecondDown < Self.doubleTapSecondDownLimit else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                if let reason = Self.secondTapBlockReason(
                    pid: targetPID, window: targetWindow, baseStamp: baseStamp, playback: playback
                ) {
                    Self.finishDoubleTap(id: id, status: reason)
                    return
                }
                guard Self.pendingGeneration == id else { return }
                guard !Task.isCancelled else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                let postElapsed = playback.now() - firstPostedAt
                guard postElapsed >= 0, postElapsed < Self.doubleTapSecondDownLimit else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                Self.pendingRelease = up2
                playback.post(down2)
                guard Self.pendingGeneration == id else { return }
                let hold = Self.doubleTapDelays.secondUp - Self.doubleTapDelays.secondDown
                await playback.sleep(hold)
                if Self.pendingGeneration == id, Self.pendingRelease === up2 {
                    Self.pendingRelease = nil
                    playback.post(up2)
                }
                guard Self.pendingGeneration == id else { return }
                guard !Task.isCancelled else {
                    Self.finishDoubleTap(id: id, status: .interrupted)
                    return
                }
                Self.finishDoubleTap(id: id, status: .posted)
            }
            return
        }
        for event in sequence { playback.post(event) }
        completion?(.posted)
    }
}
