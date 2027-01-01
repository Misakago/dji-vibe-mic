import Foundation
import RemoteCore
import Testing
@testable import MenuApp

@MainActor private final class ButtonRun {
    var time = 5000
    var tick = 0
    var intent = true
    var results: [TapAction] = []
    var shown: Beat?
    var checks = 0
    lazy var input = Interaction(now: { [unowned self] in time })

    init() {
        input.directDictation = { [unowned self] in
            checks += 1
            return intent ? .toggle : nil
        }
        input.onBeat = { [unowned self] in shown = $0 }
        input.selectorVisible = { [unowned self] in shown != nil }
        input.onResult = { [unowned self] action, focus in
            #expect(focus == nil)
            results.append(action)
        }
    }

    func report(_ down: Bool = false, delay: Int = 0) {
        input.receive(.button(pressed: down, milliseconds: tick * 110), arrived: time - delay)
        tick += 1
        time += 110
    }

    func idle(_ n: Int) { for _ in 0..<n { report() } }
}

@MainActor @Test func directPressRequiresReleaseAndIdleAndNeverOpensSelector() {
    let run = ButtonRun()
    run.idle(100)
    #expect(run.checks == 0)
    for count in 1...3 {
        run.report(true)
        #expect(run.shown == nil && run.input.isPending)
        run.report()
        #expect(run.results.count == count - 1)
        run.report()
        #expect(run.results == Array(repeating: .dictate, count: count))
        #expect(run.shown == nil && !run.input.isPending)
        run.idle(15)
    }
    #expect(run.checks == 6)
}

@MainActor @Test func directPressCannotSurviveAmbiguity() {
    for fault in ["held", "lost", "duplicate", "disconnected", "late", "extra", "mode", "cancel"] {
        let run = ButtonRun()
        run.idle(12)
        run.report(true)
        switch fault {
        case "held": run.report(true)
        case "lost": run.tick += 1
        case "duplicate": run.tick -= 1
        case "late": run.report(delay: 200)
        case "disconnected": run.input.reset(.normal, changedDevice: true)
        case "extra": run.report(); run.report(true)
        case "mode": run.intent = false
        default: run.input.cancel()
        }
        run.idle(45)
        #expect(run.results.isEmpty && run.shown == nil && !run.input.isPending, "\(fault)")
    }
}

@MainActor @Test func menuStartsByConfirmationAndStopsWithOnePressIncludingAfterUpgrade() throws {
    for legacy in [nil, true, false] as [Bool?] {
        let domain = "test.dji-vibe-mic." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        if let legacy { defaults.set(legacy, forKey: "quickStart") }
        let run = ButtonRun()
        let hub = Hub(defaults: defaults, input: run.input)
        #expect(!hub.dictationOnly && defaults.object(forKey: "quickStart") == nil)
        hub.prepareControls { _ in
            Issue.record("Practice must not inspect real dictation")
            return nil
        }
        hub.section = .practice
        var shown: Beat?
        hub.displayBeat = { shown = $0 }
        hub.selectorVisible = { shown != nil }
        run.idle(12)
        run.report(true)
        run.idle(13)
        #expect(shown != nil && hub.result == nil && !hub.practiceListening)
        run.report(true)
        run.idle(12)
        #expect(shown == nil && hub.result == .dictate && hub.practiceListening)
        run.report(true)
        run.report()
        #expect(shown == nil && hub.result == nil && hub.practiceListening)
        run.idle(12)
        #expect(shown == nil && hub.result == .dictate && !hub.practiceListening)
        run.report(true)
        run.idle(65)
        #expect(shown == nil && hub.result == nil && !hub.practiceListening)
        #expect(hub.lastDelivery == .none)
    }
}

@MainActor @Test func dictationOnlyRetainsSavedOrderAndTiming() throws {
    let domain = "test.dji-vibe-mic." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let run = ButtonRun()
    let hub = Hub(defaults: defaults, input: run.input)
    hub.prepareControls()
    hub.setControlLink(.bluetooth, transmitter: "test")
    #expect(!hub.dictationOnly && hub.requiresCalibration)
    hub.order = .legacy
    hub.dictationOnly = true
    #expect(hub.visibleActions == [.dictate] && !hub.requiresCalibration)
    hub.section = .practice
    #expect(!hub.canCalibrate)
    run.idle(12)
    run.report(true)
    run.idle(12)
    #expect(hub.practiceListening && hub.result == .dictate)
    run.report(true)
    run.idle(12)
    #expect(!hub.practiceListening && hub.result == .dictate)
    #expect(hub.lastDelivery == .none)
    let restored = Hub(defaults: defaults)
    #expect(restored.dictationOnly)
    restored.setControlLink(.bluetooth, transmitter: "test")
    restored.dictationOnly = false
    #expect(restored.requiresCalibration && restored.visibleActions == BeatOrder.legacy.actions)
    let profile = CalibrationProfile(transmitter: "test", pace: .normal, defaults: defaults)
    profile.save(330, in: defaults)
    restored.setControlLink(nil, transmitter: nil)
    restored.setControlLink(.bluetooth, transmitter: "test")
    restored.dictationOnly = true
    restored.dictationOnly = false
    #expect(restored.calibratedDelay == 330 && !restored.requiresCalibration)
}

@MainActor @Test func directUSBInputRequiresReceiverOnlyAndOneAudioDevice() throws {
    let domain = "test.dji-vibe-mic." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let hub = Hub(defaults: defaults)
    hub.preference = .usb
    hub.setControlLink(.usb, transmitter: nil)
    #expect(!hub.usesDirectUSBInput)
    hub.directUSBInput = true
    #expect(hub.usesDirectUSBInput && hub.visibleActions == [.dictate])
    #expect(!hub.hasAudioPath)
    let restored = Hub(defaults: defaults)
    #expect(restored.usesDirectUSBInput)
    #if DEBUG
    restored.previewReceiver(.single(location: 1), virtualMic: false)
    #expect(!restored.audio.inputReady)
    #expect(restored.hasAudioPath)
    restored.previewReceiver(.multiple)
    #expect(!restored.hasAudioPath)
    #endif
    restored.preference = .automatic
    #expect(!restored.usesDirectUSBInput)
}

@MainActor @Test func directUSBRestoresBluetoothActionsAndCalibration() throws {
    let domain = "test.dji-vibe-mic." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let hub = Hub(defaults: defaults)
    hub.order = .legacy
    hub.preference = .bluetooth
    hub.setControlLink(.bluetooth, transmitter: "test")
    #expect(hub.requiresCalibration)
    hub.preference = .usb
    hub.setControlLink(.usb, transmitter: nil)
    hub.directUSBInput = true
    #expect(hub.visibleActions == [.dictate])
    hub.preference = .bluetooth
    hub.setControlLink(.bluetooth, transmitter: "test")
    #expect(!hub.dictationOnly && hub.requiresCalibration)
    #expect(hub.visibleActions == BeatOrder.legacy.actions)
    hub.preference = .usb
    #expect(hub.usesDirectUSBInput)
    hub.directUSBInput = false
    #expect(hub.visibleActions == BeatOrder.legacy.actions)
}

@MainActor @Test func directUSBPreservesBothSavedChoicesAcrossRelaunch() throws {
    for saved in [false, true] {
        let domain = "test.dji-vibe-mic." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let hub = Hub(defaults: defaults)
        hub.dictationOnly = saved
        hub.preference = .usb
        hub.directUSBInput = true
        let restored = Hub(defaults: defaults)
        #expect(restored.usesDirectUSBInput && restored.dictationOnly)
        restored.preference = .bluetooth
        #expect(restored.dictationOnly == saved)
        let bluetooth = Hub(defaults: defaults)
        #expect(bluetooth.directUSBInput && !bluetooth.usesDirectUSBInput)
        #expect(bluetooth.dictationOnly == saved)
        bluetooth.preference = .usb
        bluetooth.directUSBInput = false
        #expect(bluetooth.dictationOnly == saved)
        #expect(!Hub(defaults: defaults).directUSBInput)
    }
}

@MainActor @Test func directUSBChangeDiscardsHeldAndQueuedPresses() throws {
    final class Clock { var time = 1000 }
    let clock = Clock()
    let domain = "test.dji-vibe-mic." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }
    let input = Interaction(now: { clock.time })
    let hub = Hub(defaults: defaults, input: input)
    hub.prepareControls()
    hub.preference = .usb
    hub.setControlLink(.usb, transmitter: nil)
    hub.section = .practice
    clock.time += 1500
    input.usb(true, at: clock.time)
    #expect(input.isPending)
    hub.directUSBInput = true
    #expect(!input.isPending)
    clock.time += 80
    input.usb(false, at: clock.time)
    #expect(hub.result == nil && !input.isPending)
    clock.time += 1500
    let queued = clock.time
    clock.time += 10
    hub.directUSBInput = false
    input.usb(true, at: queued)
    #expect(!input.isPending && hub.result == nil)
}

@MainActor @Test func directUSBAndPreviewNeverIssueAnEditingAction() async throws {
    for preview in [false, true] {
        let input = Interaction()
        input.directDictation = { .toggle }
        input.selectorVisible = { false }
        input.onBeat = { #expect($0 == nil) }
        var fired: [TapAction] = []
        input.onResult = { action, focus in
            #expect(focus == nil)
            fired.append(action)
        }
        if preview { input.previewTap(bluetooth: true) }
        else {
            input.usb(true, at: uptimeMS())
            input.usb(false, at: uptimeMS())
        }
        #expect(input.isPending && fired.isEmpty)
        try await Task.sleep(for: .milliseconds(230))
        #expect(fired == [.dictate] && !input.isPending)
    }
}

@MainActor @Test func modeChangeWhileHeldDoesNotReinterpretOrReplayThePress() {
    let domain = "test.dji-vibe-mic." + UUID().uuidString
    let defaults = UserDefaults(suiteName: domain)!
    defer { defaults.removePersistentDomain(forName: domain) }
    let run = ButtonRun()
    let hub = Hub(defaults: defaults, input: run.input)
    hub.prepareControls()
    hub.section = .practice
    run.idle(12)
    run.report(true)
    #expect(run.input.isPending)
    hub.dictationOnly = true
    run.idle(18)
    #expect(!run.input.isPending && hub.result == nil)
    run.report(true)
    hub.dictationOnly = false
    run.idle(18)
    #expect(!run.input.isPending && hub.result == nil)
    var shown: Beat?
    hub.displayBeat = { shown = $0 }
    hub.selectorVisible = { shown != nil }
    run.report(true)
    run.idle(13)
    #expect(shown != nil && hub.result == nil)
    run.report(true)
    run.idle(12)
    #expect(hub.practiceListening && hub.result == .dictate)
    #expect(hub.lastDelivery == .none)
}

@MainActor @Test func diagnosticsRequireAllIdleEvidence() {
    for bar in [nil, UInt32(41)] {
        for running in [false, true] {
            for input in [CodexInput.idle, .ambiguous, .other, .virtual] {
                let sample = DictationSample(bar: bar, input: input, running: running)
                #expect(!sample.busy == (bar == nil && !running && input == .idle))
                let session = DictationSession(client: 8, device: 9, sample: sample)
                #expect((session != nil) == (bar != nil && running && input == .virtual))
            }
        }
    }
}

@MainActor private func liveSession(client: Int32 = 8, device: UInt32 = 9, bar: UInt32 = 41) -> DictationSession {
    DictationSession(client: client, device: device, sample: DictationSample(bar: bar, input: .virtual, running: true))!
}

@MainActor @Test func onePressStopsOnlyTheOriginalCapture() {
    let original = liveSession()
    for end in [original, nil, liveSession(client: 7), liveSession(device: 10), liveSession(bar: 42)] {
        let run = ButtonRun()
        var current: DictationSession? = original
        run.input.directDictation = { current.map(Interaction.DirectPress.stop) }
        run.idle(12)
        run.report(true)
        run.report()
        #expect(run.shown == nil && run.results.isEmpty)
        current = end
        run.idle(60)
        #expect(run.results == (end == original ? [.dictate] : []))
        #expect(!run.input.isPending && run.shown == nil)
    }
}

@MainActor @Test func captureEndingBetweenReportsCancelsEvenIfTheWindowIsReused() {
    let run = ButtonRun()
    run.input.directDictation = { .stop(liveSession()) }
    run.idle(12)
    run.report(true)
    run.input.captureEnded()
    run.idle(16)
    #expect(run.results.isEmpty && !run.input.isPending && run.shown == nil)
}

@MainActor @Test func startingDictationWhileTheMenuIsUpCancelsPendingActions() {
    for (tick, action) in [(14, TapAction.dictate), (23, .send), (32, .undo)] {
        let run = ButtonRun()
        var listening = false
        run.input.directDictation = { listening ? .stop(liveSession()) : nil }
        run.idle(12)
        run.report(true)
        run.idle(tick - 1)
        run.report(true)
        #expect(run.shown?.selection == action)
        listening = true
        run.idle(15)
        #expect(run.results.isEmpty && !run.input.isPending && run.shown == nil)
    }
}

@MainActor @Test func aPressDuringDictationCannotConfirmAnOlderSendEvenIfCaptureEndsBeforeRelease() {
    let run = ButtonRun()
    var listening = false
    run.input.directDictation = { listening ? .stop(liveSession()) : nil }
    run.idle(12)
    run.report(true)
    run.idle(22)
    listening = true
    run.report(true)
    listening = false
    run.idle(16)
    #expect(run.results.isEmpty && !run.input.isPending && run.shown == nil)
}

@MainActor @Test func aWithheldStopDoesNotBlockTheNextAttempt() {
    let run = ButtonRun()
    run.input.directDictation = { .stop(liveSession()) }
    run.idle(12)
    for _ in 0..<2 {
        run.report(true)
        run.idle(5)
    }
    // Neither attempt was posted, so there was no successful toggle to deduplicate.
    #expect(run.results == [.dictate, .dictate] && run.shown == nil)
}

@MainActor @Test func aSlowSessionCheckCannotDeliverALateToggle() {
    let run = ButtonRun()
    var finish = false
    run.input.directDictation = { [unowned run] in
        if finish { run.time += 101 }
        return .stop(liveSession())
    }
    run.idle(12)
    run.report(true)
    finish = true
    run.idle(12)
    #expect(run.results.isEmpty && run.shown == nil)
}

@MainActor @Test func repeatedStopsDoNotToggleALingeringBarOrBlockANewCapture() {
    let run = ButtonRun()
    var session = liveSession()
    var delivered = 0
    run.input.directDictation = { .stop(session) }
    run.input.onResult = { [unowned run] action, _ in
        #expect(action == .dictate)
        delivered += 1
        run.input.didPost()
    }
    run.idle(12)
    run.report(true)
    run.idle(5)
    run.report(true) // First reader has not torn down yet.
    run.idle(5)
    #expect(delivered == 1)
    session = liveSession(bar: 42)
    run.report(true)
    run.idle(5)
    #expect(delivered == 2)
    run.input.captureEnded() // A fresh stream can reuse the same bar.
    run.report(true)
    run.idle(5)
    #expect(delivered == 3)
}

@MainActor @Test func usbStopRechecksTheSessionAfterRelease() async throws {
    for ended in [false, true] {
        let input = Interaction()
        var active = true
        input.directDictation = { active ? .stop(liveSession()) : nil }
        input.onBeat = { #expect($0 == nil) }
        var actions = [TapAction]()
        input.onResult = { action, _ in actions.append(action) }
        input.usb(true, at: uptimeMS())
        input.usb(false, at: uptimeMS())
        #expect(actions.isEmpty && input.isPending)
        active = !ended
        try await Task.sleep(for: .milliseconds(240))
        #expect(actions == (ended ? [] : [.dictate]))
        #expect(!input.isPending)
    }
}

#if DEBUG
    @MainActor @Test func physicalPressChecksCodexOnlyForMenuModeAndNeverOnIdleReports() throws {
        let domain = "test.dji-vibe-mic." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let run = ButtonRun()
        let hub = Hub(defaults: defaults, input: run.input)
        var reads = 0
        hub.prepareControls { [unowned run] audio in
            #expect(audio.virtualRunning)
            reads += 1
            return run.intent ? liveSession(device: 1) : nil
        }
        hub.previewConnectedDevice()
        hub.previewDevice(virtualRunning: true)
        // Inject a focus token and intercept the result. Never post a real shortcut.
        let target = Focus(pid: 1, window: 2, inputStamp: [])
        run.input.captureFocus = { _, _ in target }
        run.input.canSend = { true }
        var actions = [TapAction]()
        run.input.onResult = { action, focus in
            #expect(focus?.window == target.window)
            actions.append(action)
        }
        var shown: Beat?
        hub.displayBeat = { shown = $0 }
        hub.selectorVisible = { shown != nil }
        run.idle(150)
        #expect(reads == 0)
        for order in BeatOrder.choices {
            hub.order = order
            run.idle(15)
            run.report(true)
            #expect(shown == nil)
            run.idle(12)
            #expect(shown == nil)
        }
        #expect(reads == 12 && actions == Array(repeating: .dictate, count: 6))
        run.intent = false // Another application is still reading the virtual mic.
        run.report(true)
        run.report()
        #expect(shown?.armed == true && reads == 13)
        run.idle(60)
        hub.dictationOnly = true
        run.idle(12)
        run.report(true)
        run.idle(12)
        #expect(reads == 13)
        #expect(actions.count == 7)
        #expect(shown == nil)
    }
#endif
