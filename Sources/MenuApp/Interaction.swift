import Foundation
import RemoteCore

/// The physical and practice paths share the recognizers. Only physical input
/// can take a snapshot, and a practice session can never use an old snapshot.
final class Interaction {
    private let now: @MainActor () -> Int
    private var radio = RadioClicks(bluetoothDelay: BeatTiming.defaultDelay)
    private var bluetoothDelay = BeatTiming.defaultDelay

    private var order = BeatOrder.standard

    func setOrder(_ value: BeatOrder) {
        guard order != value else { return }
        order = value
        reset(pace)
    }

    func setBluetoothDelay(_ delay: Int) {
        guard bluetoothDelay != delay else { return }
        bluetoothDelay = delay
        reset(pace)
    }
    private var timed = Clicks()
    private var pending: Task<Void, Never>?
    private var focus: Focus?
    private var previewOnly = false
    private var lastSource: Source?
    private var pace = Pace.normal
    private var interruptedUntil = 0
    private var warmup: RadioWarmup?
    private var radioStart: (host: Int, device: Int)?
    var isPending: Bool { timed.deadline != nil || radio.clicks.deadline != nil }

    enum Source { case bluetooth, usb, preview }
    // Entering or leaving Practice discards any in-flight selection.
    var practicing = false {
        didSet { reset(pace) }
    }
    // Capture the choice at the first edge. A change of state can cancel
    // a direct press, never reinterpret it as a menu confirmation.
    enum DirectPress: Equatable {
        case toggle
        case stop(DictationSession)
    }
    var directDictation: () -> DirectPress? = { nil }
    private var direct: DirectPress?
    private var pendingStop: DictationSession?
    private var lastStop: (session: DictationSession, time: Int)?

    var canSend: () -> Bool = { false }
    var captureFocus: (Int, (DeliveryStatus) -> Void) -> Focus? = { Focus.current(since: $0, blocked: $1) }
    var releasePendingKeys: () -> Void = { Focus.releasePendingKeys() }
    private(set) var blockedReason: DeliveryStatus = .window
    var selectorVisible: () -> Bool = { true }
    var onBeat: (Beat?) -> Void = { _ in }
    private var beat: Beat? {
        didSet { if beat != oldValue { onBeat(beat) } }
    }
    var onProgress: (Int) -> Void = { _ in }
    var onPhysicalPracticePress: (Link) -> Void = { _ in }
    var onResult: (TapAction, Focus?) -> Void = { _, _ in }

    init(now: @escaping @MainActor () -> Int = uptimeMS) { self.now = now }

    // A posted toggle may take a moment to tear down the bar and input.
    // Do not block a retry if permission or focus prevented the first post.
    func didPost() {
        if case .stop(let session) = direct {
            lastStop = (session, now())
            pendingStop = nil
        } else if let session = pendingStop {
            pendingStop = nil
            lastStop = (session, now())
        }
    }

    func didFailDelivery() {
        pendingStop = nil
    }

    func captureEnded() {
        lastStop = nil
        pendingStop = nil
        if case .stop = direct { cancel() }
    }

    private func quarantine(at time: Int, pace: Pace) {
        // Device ticks round the window up naturally. The host may have
        // slight jitter and must independently establish the full interval.
        let requested = max(self.pace.rawValue, pace.rawValue) + Clicks.reportMS
        let quiet = max(warmup?.quiet ?? 0, requested)
        interruptedUntil = max(interruptedUntil, time + quiet)
        warmup = RadioWarmup(quiet: quiet)
    }

    func reset(_ pace: Pace, changedDevice: Bool = false) {
        // A new receiver or a wake-up may expose only an old confirmation press.
        // Wait out one quiet interval before arming a physical source.
        // A cancel followed by a slower preset must also extend the guard.
        // A faster preset cannot release the tail of a slower gesture.
        // Gaps, ambiguous levels and HID bounce clear the deadline before
        // reset. Rebuilding must not discard their remaining quiet interval.
        let time = now()
        let rejected = radio.isBlocked || (lastSource == .usb && timed.isBlocked(at: time))
        if changedDevice || isPending || rejected || (warmup != nil && self.pace != pace) {
            quarantine(at: time, pace: pace)
        }
        self.pace = pace
        pending?.cancel()
        direct = nil
        pendingStop = nil
        focus = nil
        radioStart = nil
        lastSource = nil
        timed = Clicks(pace: pace, order: order)
        radio = RadioClicks(pace: pace, bluetoothDelay: bluetoothDelay, order: order)
        beat = nil
        releasePendingKeys()
        onProgress(0)
    }

    func cancel() {
        // Closing settings can also rebuild the recognizers. A later reset
        // cannot infer the quiet period from an already cancelled gesture.
        if isPending { quarantine(at: now(), pace: pace) }
        direct = nil
        pendingStop = nil
        radioStart = nil
        if timed.deadline != nil { timed.interrupt(at: now()) }
        if radio.clicks.deadline != nil { radio.interrupt() }
        pending?.cancel()
        focus = nil
        beat = nil
        releasePendingKeys()
        onProgress(0)
    }

    private func begin(_ source: Source) {
        if lastSource != source {
            reset(pace)
            lastSource = source
        }
    }

    private func progress(_ clicks: Clicks, first: Bool, arrived: Int) {
        if first, clicks.isDown {
            previewOnly = practicing || lastSource == .preview || !canSend()
            blockedReason = .window
            focus = previewOnly ? nil : captureFocus(arrived) { blockedReason = $0 }
        }
        guard let start = clicks.start else {
            onProgress(0)
            focus = nil
            beat = nil
            return
        }
        if clicks.direct {
            onProgress(1)
            beat = nil
            return
        }
        onProgress(clicks.selection == nil ? 1 : 2)
        // Visibility is independent of keyboard access. A missing initial
        // snapshot stays nil through confirmation, even if access changes.
        beat = Beat(start: radioStart?.host ?? start, timing: clicks.timing,
                    armed: clicks.selection != nil || !clicks.isDown, selection: clicks.selection)
    }

    // A recording may have started from the keyboard since the menu opened.
    // Discard the press even if recording ends again before the idle guard.
    private func canConfirmMenu() -> Bool {
        direct == nil && selectorVisible() && directDictation() == nil
    }

    private func finish(_ gesture: TapAction) {
        // A confirmation is provisional through release and the idle guard.
        // Don't deliver it if the selector vanished during that interval.
        guard direct == nil ? selectorVisible() : gesture == .dictate else { cancel(); return }
        // Recheck menu actions too. A recording that began while the
        // selector was open must never turn a pending press into Send.
        let check = now()
        guard directDictation() == direct, now() - check < 100 else { cancel(); return }
        if case .stop(let session) = direct, let lastStop,
           lastStop.session == session, check - lastStop.time < 1500 {
            cancel()
            return
        }
        if case .stop(let session) = direct { pendingStop = session } else { pendingStop = nil }
        beat = nil
        onProgress(0)
        onResult(gesture, previewOnly || !canSend() ? nil : focus)
        direct = nil
        focus = nil
    }

    func receive(_ event: Radio.Signal, arrived: Int) {
        // Idle telemetry must not cancel clicks on the on-screen test button.
        if lastSource == .preview && timed.deadline != nil { return }
        begin(.bluetooth)
        guard abs(now() - arrived) < 170 else {
            reset(pace, changedDevice: true)
            return
        }
        if var window = warmup {
            // Prime the recognizer with real releases during the guard.
            // A blocked press is never replayed or used to capture focus.
            guard window.accepts(event, arrived: arrived, notBefore: interruptedUntil) else {
                warmup = window
                // Only the last verified release can be a baseline. The
                // window already accounts for gaps and rejected presses.
                radio = RadioClicks(pace: pace, bluetoothDelay: bluetoothDelay, order: order)
                if case .button(false, _) = event { _ = radio.consume(event) }
                return
            }
            warmup = nil
        }
        let first = radio.clicks.deadline == nil
        if first { direct = nil }
        if case .button(let pressed, let device) = event {
            if first && pressed {
                radioStart = (arrived, device)
                if radio.ready && !radio.clicks.isBlocked(at: device) { direct = directDictation() }
            }
            // Require the same choice on the display clock and the device
            // clock. A late packet near a boundary must never become Send.
            if pressed, !first, let start = radioStart {
                let clicks = radio.clicks
                let candidate = clicks.confirmationAction(after: device - start.device)
                guard canConfirmMenu(), clicks.confirmationAction(after: arrived - start.host) == candidate,
                      clicks.confirmationAction(after: now() - start.host) == candidate else {
                    reset(pace, changedDevice: true)
                    return
                }
            }
            // Even CRC-valid frames can arrive in a stale backlog. Do not
            // let a burst of old history stand in for a real quiet interval.
            if let start = radioStart, abs((arrived - start.host) - (device - start.device)) >= 170 {
                reset(pace, changedDevice: true)
                return
            }
        }
        let wasDown = radio.clicks.isDown
        if let result = radio.consume(event, directDictation: direct != nil) {
            finish(result)
        } else {
            if practicing, wasDown, !radio.clicks.isDown, radio.clicks.start != nil {
                onPhysicalPracticePress(.bluetooth)
            }
            progress(radio.clicks, first: first, arrived: arrived)
        }
        if radio.clicks.deadline == nil { radioStart = nil }
    }

    func usb(_ pressed: Bool, at time: Int) {
        if lastSource == .preview && timed.deadline != nil { return }
        begin(.usb)
        if time <= interruptedUntil {
            if pressed { quarantine(at: time, pace: pace) }
            return
        }
        guard abs(now() - time) < 170 else { reset(pace, changedDevice: true); return }
        // The HID timestamp has satisfied the host guard. A physical
        // handover starts a fresh guard for the next radio connection.
        warmup = nil
        timedEdge(pressed, time)
    }

    func previewTap(bluetooth: Bool = false) {
        begin(.preview)
        let timing = BeatTiming(pace: pace, bluetoothDelay: bluetooth ? 0 : nil, order: order)
        if timed.timing != timing {
            let inFlight = isPending
            cancel()
            timed = Clicks(pace: pace, bluetoothPreview: bluetooth, order: order)
            if inFlight { return }
        }
        let time = now()
        timedEdge(true, time)
        timedEdge(false, time)
    }

    private func timedEdge(_ pressed: Bool, _ time: Int) {
        pending?.cancel()
        let first = timed.deadline == nil
        if pressed, let start = timed.start,
            !canConfirmMenu() || timed.timing.action(at: time - start) != timed.timing.action(at: now() - start)
        {
            cancel()
            return
        }
        if first { direct = pressed && !timed.isBlocked(at: time) ? directDictation() : nil }
        let wasDown = timed.isDown
        timed.update(pressed: pressed, at: time, directDictation: direct != nil)
        if practicing, lastSource == .usb, wasDown, !pressed, timed.start != nil {
            onPhysicalPracticePress(.usb)
        }
        progress(timed, first: first, arrived: time)
        guard let deadline = timed.deadline else { return }
        pending = Task { [weak self, now] in
            // Let queued USB input stamped just before the deadline run first.
            do { try await Task.sleep(for: .milliseconds(max(1, deadline + 18 - now()))) } catch { return }
            guard let self, !Task.isCancelled else { return }
            if let result = self.timed.resolve(at: now()) {
                self.finish(result)
            } else {
                self.cancel()
            }
        }
    }
}

/// Both clocks must see an uninterrupted quiet interval. Device time alone
/// can race through a backlog, while host time alone can span a radio gap.
private struct RadioWarmup {
    let quiet: Int
    private var firstIdle: (host: Int, device: Int)?
    private var last: (host: Int, device: Int)?

    init(quiet: Int) { self.quiet = quiet }

    mutating func accepts(_ signal: Radio.Signal, arrived: Int, notBefore: Int) -> Bool {
        guard case .button(let down, let device) = signal else {
            firstIdle = nil
            last = nil
            return false
        }
        if let last, device - last.device != Clicks.reportMS || arrived < last.host
            || abs((arrived - last.host) - Clicks.reportMS) >= 170
        {
            firstIdle = nil
        }
        last = (arrived, device)
        if let start = firstIdle {
            let hostSpan = arrived - start.host
            let deviceSpan = device - start.device
            if abs(hostSpan - deviceSpan) >= 170 {
                firstIdle = nil
            } else if arrived >= notBefore && hostSpan >= quiet && deviceSpan >= quiet {
                return true
            }
        }
        if down { firstIdle = nil } else if firstIdle == nil { firstIdle = last }
        return false
    }
}
