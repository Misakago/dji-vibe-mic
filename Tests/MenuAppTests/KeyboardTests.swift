import CoreGraphics
import Foundation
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

@MainActor private final class FakeDoubleTap {
    struct RecordedEvent: Equatable {
        let type: CGEventType
        let keyCode: Int64
        let flags: CGEventFlags
    }

    var time = 1000
    var sleepCount = 0
    var events: [RecordedEvent] = []
    var onSleep: (@MainActor (Int) async -> Void)?
    let pid: pid_t = 23
    let window: CGWindowID = 42
    let stamp: [UInt32] = [1, 0, 0, 0, 0, 10, 0]

    var focus: Focus { Focus(pid: pid, window: window, inputStamp: stamp) }

    func playback() -> Focus.Playback {
        Focus.Playback(
            now: { self.time },
            sleep: { ms in
                self.sleepCount += 1
                self.time += ms
                await self.onSleep?(self.sleepCount)
            },
            current: { _ in self.focus },
            authorized: { true },
            secureInput: { false },
            activity: { self.stamp },
            frontmostPID: { self.pid },
            modifiersEmpty: { true },
            foregroundWindow: { _ in self.window },
            post: { event in
                self.events.append(
                    RecordedEvent(
                        type: event.type,
                        keyCode: event.getIntegerValueField(.keyboardEventKeycode),
                        flags: event.flags))
            })
    }
}

@MainActor private func makeDoubleTapHub(
    fake: FakeDoubleTap,
    stopSession: DictationSession? = nil
) throws -> (domain: String, defaults: UserDefaults, hub: Hub, input: Interaction, blocked: () -> Int) {
    let domain = "doubletap." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    CalibrationProfile(transmitter: "unit", pace: .normal, defaults: defaults).save(550, in: defaults)
    let input = Interaction(now: { fake.time })
    // Use the same isolated audio route in debug and optimized tests.
    let hub = Hub(
        defaults: defaults, input: input,
        initialAudio: .init(virtualID: 1, virtualWritable: true, component: .ready))
    hub.save(Shortcut(63, doubleTap: true), for: .dictate)
    hub.readAccess = { .allowed }
    hub.prepareControls(readSession: { _ in stopSession })
    input.captureFocus = { _, _ in fake.focus }
    input.directDictation = { stopSession.map { .stop($0) } }
    hub.setControlLink(.bluetooth, transmitter: "unit")
    var blocked = 0
    hub.displayBlocked = { blocked += 1 }
    hub.selectorVisible = { true }
    hub.sendShortcut = { focus, shortcut, completion in
        focus.send(shortcut, playback: fake.playback(), completion: completion)
    }
    return (domain, defaults, hub, input, { blocked })
}

@MainActor private func sendBluetoothStopPress(
    input: Interaction, fake: FakeDoubleTap, tick: inout Int, idleBefore: Int = 12,
    triggered: () -> Bool = { false }
) {
    for _ in 0..<idleBefore {
        fake.time += Clicks.reportMS
        tick += Clicks.reportMS
        input.receive(.button(pressed: false, milliseconds: tick), arrived: fake.time)
    }
    fake.time += Clicks.reportMS
    tick += Clicks.reportMS
    input.receive(.button(pressed: true, milliseconds: tick), arrived: fake.time)
    for _ in 0..<5 {
        if triggered() { break }
        fake.time += Clicks.reportMS
        tick += Clicks.reportMS
        input.receive(.button(pressed: false, milliseconds: tick), arrived: fake.time)
    }
}

@MainActor private func testDictationSession(client: Int32 = 8, device: UInt32 = 9, bar: UInt32 = 41) -> DictationSession {
    DictationSession(client: client, device: device, sample: DictationSample(bar: bar, input: .virtual, running: true))!
}

@MainActor private func waitForDelivery(_ hub: Hub, fake: FakeDoubleTap, _ condition: @MainActor () -> Bool) async {
    for _ in 0..<50 {
        if condition() { return }
        await Task.yield()
    }
    Issue.record("Timed out waiting for double-tap delivery (lastDelivery=\(hub.lastDelivery), events=\(fake.events.count))")
}

@MainActor @Test func doubleTapNormalPlaybackPostsBothPairsAndRecordsPost() async throws {
    defer { Focus.releasePendingKeys() }
    let fake = FakeDoubleTap()
    let session = testDictationSession()
    let env = try makeDoubleTapHub(fake: fake, stopSession: session)
    defer { env.defaults.removePersistentDomain(forName: env.domain) }

    var started = false
    var done = false
    var sawFirstDownOnly = false
    fake.onSleep = { step in
        if step == 1 {
            // Hub must not report .posted before the second tap finishes.
            sawFirstDownOnly = env.hub.lastDelivery == .none && fake.events.count == 1
        }
    }
    let originalSend = env.hub.sendShortcut
    env.hub.sendShortcut = { focus, shortcut, completion in
        started = true
        originalSend(focus, shortcut) { status in
            completion(status)
            done = true
        }
    }

    var tick = 0
    sendBluetoothStopPress(input: env.input, fake: fake, tick: &tick, triggered: { started })
    await waitForDelivery(env.hub, fake: fake) { done }

    #expect(sawFirstDownOnly)
    #expect(fake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(env.hub.lastDelivery == .posted)
    #expect(env.hub.withheld == 0)
    #expect(env.blocked() == 0)

    // Verify didPost() recorded the stop session after the second tap finished.
    var retryDelivered = false
    env.hub.sendShortcut = { _, _, _ in retryDelivered = true }
    sendBluetoothStopPress(input: env.input, fake: fake, tick: &tick, idleBefore: 2)
    #expect(!retryDelivered)
}

@MainActor @Test func doubleTapStallDuringGapPostsOnlyFirstPairAndReportsInterrupted() async throws {
    defer { Focus.releasePendingKeys() }
    let fake = FakeDoubleTap()
    var sawPendingDuringGap = false
    let session = testDictationSession()
    let env = try makeDoubleTapHub(fake: fake, stopSession: session)
    defer { env.defaults.removePersistentDomain(forName: env.domain) }

    fake.onSleep = { step in
        if step == 2 {
            sawPendingDuringGap = env.hub.lastDelivery == .none && fake.events.count == 2
            // Simulate a 1-second main actor stall between first up and second down.
            fake.time += 1000
        }
    }

    var started = false
    var done = false
    let originalSend = env.hub.sendShortcut
    env.hub.sendShortcut = { focus, shortcut, completion in
        started = true
        originalSend(focus, shortcut) { status in
            completion(status)
            done = true
        }
    }

    var tick = 0
    sendBluetoothStopPress(input: env.input, fake: fake, tick: &tick, triggered: { started })
    await waitForDelivery(env.hub, fake: fake) { done }

    #expect(sawPendingDuringGap)
    #expect(fake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(env.hub.lastDelivery == .interrupted)
    #expect(env.hub.withheld == 1)
    #expect(env.blocked() == 1)

    // Verify didPost() was NOT called, so a retry for the same stop session proceeds.
    var retryDelivered = false
    env.hub.sendShortcut = { _, _, completion in
        retryDelivered = true
        completion(.posted)
    }
    sendBluetoothStopPress(input: env.input, fake: fake, tick: &tick, idleBefore: 2)
    #expect(retryDelivered)
}

@MainActor @Test func doubleTapDisconnectDuringGapCancelsAndReportsInterrupted() async throws {
    defer { Focus.releasePendingKeys() }
    let fake = FakeDoubleTap()
    let env = try makeDoubleTapHub(fake: fake)
    defer { env.defaults.removePersistentDomain(forName: env.domain) }

    var completions: [DeliveryStatus] = []
    let originalSend = env.hub.sendShortcut
    env.hub.sendShortcut = { focus, shortcut, completion in
        originalSend(focus, shortcut) { status in
            completions.append(status)
            completion(status)
        }
    }

    fake.onSleep = { step in
        if step == 2 {
            #expect(fake.events.count == 2)
            #expect(env.hub.lastDelivery == .none)
            // Losing the receiver during the gap must cancel playback and report interruption immediately.
            env.hub.setControlLink(nil, transmitter: nil)
            #expect(env.hub.lastDelivery == .interrupted)
            #expect(env.hub.withheld == 1)
            #expect(env.blocked() == 1)
        }
    }

    env.input.onResult(.dictate, fake.focus)
    await waitForDelivery(env.hub, fake: fake) { !completions.isEmpty }
    // Give the cancelled task extra turns to ensure it does not post a second tap or double-complete.
    for _ in 0..<10 { await Task.yield() }

    #expect(fake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(completions == [.interrupted])
    #expect(env.hub.lastDelivery == .interrupted)
    #expect(env.hub.withheld == 1)
    #expect(env.blocked() == 1)
}

@MainActor @Test func doubleTapBalancesOutstandingDownOnDisconnectOrStallBeforeFirstUp() async throws {
    defer { Focus.releasePendingKeys() }

    // Disconnect while down1 is still held.
    let disconnectFake = FakeDoubleTap()
    let disconnectEnv = try makeDoubleTapHub(fake: disconnectFake)
    defer { disconnectEnv.defaults.removePersistentDomain(forName: disconnectEnv.domain) }
    var disconnectStatuses: [DeliveryStatus] = []
    let origDisconnect = disconnectEnv.hub.sendShortcut
    disconnectEnv.hub.sendShortcut = { focus, shortcut, completion in
        origDisconnect(focus, shortcut) { status in
            disconnectStatuses.append(status)
            completion(status)
        }
    }
    disconnectFake.onSleep = { step in
        if step == 1 {
            #expect(disconnectFake.events.count == 1)
            disconnectEnv.hub.setControlLink(nil, transmitter: nil)
            #expect(disconnectFake.events.count == 2)
            #expect(disconnectEnv.hub.lastDelivery == .interrupted)
        }
    }
    disconnectEnv.input.onResult(.dictate, disconnectFake.focus)
    await waitForDelivery(disconnectEnv.hub, fake: disconnectFake) { !disconnectStatuses.isEmpty }
    for _ in 0..<10 { await Task.yield() }
    #expect(disconnectFake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(disconnectStatuses == [.interrupted])
    #expect(disconnectEnv.hub.withheld == 1)

    // 1-second stall before first up still releases down1 and skips down2.
    let stallFake = FakeDoubleTap()
    stallFake.onSleep = { step in
        if step == 1 { stallFake.time += 1000 }
    }
    let stallEnv = try makeDoubleTapHub(fake: stallFake)
    defer { stallEnv.defaults.removePersistentDomain(forName: stallEnv.domain) }
    var stallStatuses: [DeliveryStatus] = []
    let origStall = stallEnv.hub.sendShortcut
    stallEnv.hub.sendShortcut = { focus, shortcut, completion in
        origStall(focus, shortcut) { status in
            stallStatuses.append(status)
            completion(status)
        }
    }
    stallEnv.input.onResult(.dictate, stallFake.focus)
    await waitForDelivery(stallEnv.hub, fake: stallFake) { !stallStatuses.isEmpty }
    #expect(stallFake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(stallStatuses == [.interrupted])
    #expect(stallEnv.hub.lastDelivery == .interrupted)
    #expect(stallEnv.hub.withheld == 1)
}

@MainActor @Test func doubleTapConfirmedActionEmitsOneSequenceAndPracticeEmitsNone() async throws {
    defer { Focus.releasePendingKeys() }

    // One confirmed selector/dictate action emits exactly one full double-tap sequence.
    let actionFake = FakeDoubleTap()
    let actionEnv = try makeDoubleTapHub(fake: actionFake)
    defer { actionEnv.defaults.removePersistentDomain(forName: actionEnv.domain) }
    var actionCompletions: [DeliveryStatus] = []
    let origAction = actionEnv.hub.sendShortcut
    actionEnv.hub.sendShortcut = { focus, shortcut, completion in
        origAction(focus, shortcut) { status in
            actionCompletions.append(status)
            completion(status)
        }
    }
    actionEnv.input.onResult(.dictate, actionFake.focus)
    await waitForDelivery(actionEnv.hub, fake: actionFake) { !actionCompletions.isEmpty }
    #expect(actionFake.events == [
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
        .init(type: .flagsChanged, keyCode: 63, flags: .maskSecondaryFn),
        .init(type: .flagsChanged, keyCode: 63, flags: []),
    ])
    #expect(actionCompletions == [.posted])
    #expect(actionEnv.hub.lastDelivery == .posted)

    // In Practice mode, a confirmed action updates practice state and posts zero keyboard events.
    let practiceFake = FakeDoubleTap()
    let practiceEnv = try makeDoubleTapHub(fake: practiceFake)
    defer { practiceEnv.defaults.removePersistentDomain(forName: practiceEnv.domain) }
    practiceEnv.hub.section = .practice
    var sendCalled = false
    practiceEnv.hub.sendShortcut = { _, _, _ in sendCalled = true }
    practiceEnv.input.onResult(.dictate, practiceFake.focus)
    for _ in 0..<10 { await Task.yield() }
    #expect(!sendCalled)
    #expect(practiceFake.events.isEmpty)
    #expect(practiceEnv.hub.result == .dictate)
    #expect(practiceEnv.hub.resultIndex == 1)
    #expect(practiceEnv.hub.lastDelivery == .none)
    #expect(practiceEnv.hub.withheld == 0)
}
