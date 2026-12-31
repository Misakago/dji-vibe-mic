import CoreGraphics
import Testing
import RemoteCore
@testable import MenuApp

// These are real Core Graphics events. None are posted to the user's session.
@MainActor @Test func generatedEventsIncludeEveryRelease() {
    let defaults = Bindings()
    let custom = [
        Shortcut(61), Shortcut(63), Shortcut(36, [.maskCommand, .maskShift]),
        Shortcut(9, Shortcut.mask), Shortcut(122),
    ] + Shortcut.modifierKeys.map { Shortcut($0.0, doubleTap: true) }
    for key in TapAction.allCases.map({ defaults[$0] }) + custom {
        let events = Focus.events(for: key)
        #expect(events.count == key.strokes.count)
        #expect(events.last?.flags == [])
        for (event, step) in zip(events, key.strokes) {
            let expected: CGEventType = step.modifier ? .flagsChanged : (step.pressed ? .keyDown : .keyUp)
            #expect(event.type == expected)
            #expect(event.getIntegerValueField(.keyboardEventKeycode) == Int64(step.key))
            #expect(event.flags == step.flags)
            #expect(event.getIntegerValueField(.keyboardEventAutorepeat) == 0)
        }
    }
    #expect(Focus.events(for: Shortcut(0)).isEmpty)
    #expect(Focus.events(for: Shortcut(57)).isEmpty)
}

@MainActor @Test func shortcutDescriptionsDoNotDependOnPunctuation() {
    #expect(Shortcut.standard(.dictate).spoken == "Control，Option，D")
    #expect(Shortcut.standard(.send).spoken == "Return")
    #expect(Shortcut.standard(.undo).spoken == "Command，Z")
    #expect(Shortcut(61).spoken == "右 Option")
    #expect(Shortcut(49, Shortcut.mask).spoken == "Control，Option，Shift，Command，空格")
    #expect(Shortcut(63, doubleTap: true).keycaps == ["fn ×2"])
    #expect(Shortcut(55, doubleTap: true).keycaps == ["左 ⌘ ×2"])
    #expect(Shortcut(61, doubleTap: true).keycaps == ["右 ⌥ ×2"])
    #expect(Shortcut(63, doubleTap: true).spoken == "连按两次 fn")
    #expect(Shortcut(61, doubleTap: true).spoken == "连按两次 右 Option")
}

@MainActor @Test func inputBetweenHardwareArrivalAndFocusSnapshotCancels() {
    for kind: CGEventType in [
        .leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .keyUp, .flagsChanged, .scrollWheel,
    ] {
        #expect(!Focus.quiet(since: 100, now: 185) { $0 == kind ? 0.030 : 5 })
    }
    #expect(!Focus.quiet(since: 100, now: 185) { _ in 0.086 })
    #expect(Focus.quiet(since: 100, now: 185) { _ in 0.120 })
    #expect(!Focus.quiet(since: 100, now: 270) { _ in 5 })
    #expect(!Focus.quiet(since: 200, now: 185) { _ in 5 })
    #expect(!Focus.quiet(since: 100, now: 185) { _ in .nan })
}

@MainActor @Test func allShortcutsUseTheSameWindowWithoutAnEditorSnapshot() {
    let start = Focus(pid: 23, window: 42, inputStamp: [1, 0, 0])
    let stable = Focus(pid: 23, window: 42, inputStamp: [1, 0, 0])
    #expect(start.blockedReason(at: stable) == nil)
    #expect(start.blockedReason(at: Focus(pid: 24, window: 42, inputStamp: [1, 0, 0])) == .window)
    #expect(start.blockedReason(at: Focus(pid: 23, window: 43, inputStamp: [1, 0, 0])) == .window)
    #expect(start.blockedReason(at: Focus(pid: 23, window: 42, inputStamp: [2, 0, 0])) == .activity)
    for action in TapAction.allCases {
        let shortcut = Shortcut.standard(action)
        let events = Focus.events(for: shortcut)
        #expect(events.filter { $0.type == .keyDown }.count == 1)
        #expect(events.filter { $0.type == .keyUp }.count == 1)
        #expect(events.first { $0.type == .keyDown }?.getIntegerValueField(.keyboardEventKeycode) == Int64(shortcut.key))
    }
}

@MainActor @Test func floatingDictationBarDoesNotChangeForegroundWindowIdentity() {
    func entry(_ pid: pid_t, _ layer: Int, _ id: CGWindowID) -> [String: Any] {
        [kCGWindowOwnerPID as String: pid, kCGWindowLayer as String: layer, kCGWindowNumber as String: id]
    }
    let windows = [entry(23, 3, 7), entry(24, 0, 3), entry(23, 0, 42), entry(23, 0, 43)]
    #expect(Focus.foregroundWindow(pid: 23, windows: windows) == 42)
    #expect(Focus.foregroundWindow(pid: 26, windows: windows) == nil)
}

@MainActor @Test func secondTapGuardAllowsOnlyOwnFlagsChanged() {
    let base: [UInt32] = [10, 20, 30, 40, 50, 60, 70]
    #expect(Focus.allowsSecondTap(initial: base, current: base))
    #expect(Focus.allowsSecondTap(initial: base, current: [10, 20, 30, 40, 50, 61, 70]))
    #expect(Focus.allowsSecondTap(initial: base, current: [10, 20, 30, 40, 50, 62, 70]))
    #expect(!Focus.allowsSecondTap(initial: base, current: [10, 20, 30, 40, 50, 63, 70]))
    for idx in [0, 1, 2, 3, 4, 6] {
        var changed = base
        changed[idx] &+= 1
        #expect(!Focus.allowsSecondTap(initial: base, current: changed))
    }
    var wrapBase = base
    wrapBase[5] = .max
    #expect(Focus.allowsSecondTap(initial: wrapBase, current: [10, 20, 30, 40, 50, 1, 70]))
    #expect(!Focus.allowsSecondTap(initial: wrapBase, current: [10, 20, 30, 40, 50, 2, 70]))
    #expect(!Focus.allowsSecondTap(initial: base, current: []))
}

@MainActor @Test func keyRecorderCaptureDistinguishesSingleAndDoubleModifierTaps() {
    for (key, flag) in Shortcut.modifierKeys {
        var single = KeyRecorder.Capture()
        #expect(single.handleFlagsChanged(keyCode: key, flags: flag) == .ignore)
        guard case .wait(key, let gen) = single.handleFlagsChanged(keyCode: key, flags: []) else {
            Issue.record("expected wait for key \(key)")
            continue
        }
        #expect(single.pendingKey == key)
        #expect(single.handleTimeout(generation: gen + 1) == .ignore)
        #expect(single.handleTimeout(generation: gen) == .save(Shortcut(key)))
        #expect(single.pendingKey == nil)

        var double = KeyRecorder.Capture()
        #expect(double.handleFlagsChanged(keyCode: key, flags: flag) == .ignore)
        guard case .wait(key, let gen1) = double.handleFlagsChanged(keyCode: key, flags: []) else {
            Issue.record("expected wait for key \(key)")
            continue
        }
        // Pressing the same modifier again suspends timeout even if released late.
        #expect(double.handleFlagsChanged(keyCode: key, flags: flag) == .ignore)
        #expect(double.handleTimeout(generation: gen1) == .ignore)
        #expect(double.pendingKey == key)
        #expect(double.handleFlagsChanged(keyCode: key, flags: []) == .save(Shortcut(key, doubleTap: true)))
    }
}

@MainActor @Test func keyRecorderCaptureHandlesInterruptionsAndCancel() {
    // Switching from Left Cmd to Right Cmd resets the pending single tap.
    var switchSide = KeyRecorder.Capture()
    #expect(switchSide.handleFlagsChanged(keyCode: 55, flags: .maskCommand) == .ignore)
    guard case .wait(55, let leftGen) = switchSide.handleFlagsChanged(keyCode: 55, flags: []) else {
        Issue.record("expected wait for left cmd")
        return
    }
    #expect(switchSide.handleFlagsChanged(keyCode: 54, flags: .maskCommand) == .ignore)
    #expect(switchSide.handleTimeout(generation: leftGen) == .ignore)
    guard case .wait(54, let rightGen) = switchSide.handleFlagsChanged(keyCode: 54, flags: []) else {
        Issue.record("expected wait for right cmd")
        return
    }
    #expect(switchSide.handleTimeout(generation: rightGen) == .save(Shortcut(54)))

    // Adding a second modifier cancels the candidate/pending tap.
    var chord = KeyRecorder.Capture()
    #expect(chord.handleFlagsChanged(keyCode: 55, flags: .maskCommand) == .ignore)
    #expect(chord.handleFlagsChanged(keyCode: 56, flags: [.maskCommand, .maskShift]) == .ignore)
    #expect(chord.handleFlagsChanged(keyCode: 56, flags: .maskCommand) == .ignore)
    #expect(chord.handleFlagsChanged(keyCode: 55, flags: []) == .ignore)

    // KeyDown cancels pending wait and saves the chord (or cancels on bare Esc).
    var keyInterrupt = KeyRecorder.Capture()
    _ = keyInterrupt.handleFlagsChanged(keyCode: 63, flags: .maskSecondaryFn)
    guard case .wait(63, let fnGen) = keyInterrupt.handleFlagsChanged(keyCode: 63, flags: []) else {
        Issue.record("expected wait for fn")
        return
    }
    #expect(keyInterrupt.handleKeyDown(keyCode: 8, flags: .maskCommand, isRepeat: false) == .save(Shortcut(8, .maskCommand)))
    #expect(keyInterrupt.handleTimeout(generation: fnGen) == .ignore)

    var escCancel = KeyRecorder.Capture()
    _ = escCancel.handleFlagsChanged(keyCode: 63, flags: .maskSecondaryFn)
    guard case .wait(63, let escGen) = escCancel.handleFlagsChanged(keyCode: 63, flags: []) else {
        Issue.record("expected wait for fn")
        return
    }
    #expect(escCancel.handleKeyDown(keyCode: 53, flags: [], isRepeat: false) == .cancel)
    #expect(escCancel.handleTimeout(generation: escGen) == .ignore)

    // Repeat keyDown is ignored and clears pending state.
    var repeatKey = KeyRecorder.Capture()
    _ = repeatKey.handleFlagsChanged(keyCode: 63, flags: .maskSecondaryFn)
    _ = repeatKey.handleFlagsChanged(keyCode: 63, flags: [])
    #expect(repeatKey.handleKeyDown(keyCode: 8, flags: .maskCommand, isRepeat: true) == .ignore)
    #expect(repeatKey.pendingKey == nil)

    // Esc with a modifier held records Esc+modifier instead of cancelling.
    var escChord = KeyRecorder.Capture()
    #expect(escChord.handleKeyDown(keyCode: 53, flags: .maskCommand, isRepeat: false) == .save(Shortcut(53, .maskCommand)))

    // Non-modifier flagsChanged (e.g. Caps Lock) and clear() reset pending state.
    var caps = KeyRecorder.Capture()
    _ = caps.handleFlagsChanged(keyCode: 63, flags: .maskSecondaryFn)
    _ = caps.handleFlagsChanged(keyCode: 63, flags: [])
    #expect(caps.handleFlagsChanged(keyCode: 57, flags: .maskAlphaShift) == .ignore)
    #expect(caps.pendingKey == nil)

    var focusLoss = KeyRecorder.Capture()
    _ = focusLoss.handleFlagsChanged(keyCode: 58, flags: .maskAlternate)
    guard case .wait(58, let optGen) = focusLoss.handleFlagsChanged(keyCode: 58, flags: []) else {
        Issue.record("expected wait for opt")
        return
    }
    focusLoss.clear()
    #expect(focusLoss.handleTimeout(generation: optGen) == .ignore)
}
