import Foundation
import RemoteCore

/// The physical and practice paths share the recognizers. Only physical input
/// can take a snapshot, and a practice session can never use an old snapshot.
final class Interaction {
    private var radio = RadioClicks()
    private var timed = Clicks()
    private var pending: Task<Void, Never>?
    private var focus: Focus?
    private var previewOnly = false
    private var lastSource: Source?
    private var pace = Pace.normal
    private var interruptedUntil = 0
    private var radioStart: (host: Int, device: Int)?
    var isPending: Bool { timed.deadline != nil || radio.clicks.deadline != nil }

    enum Source { case bluetooth, usb, preview }
    var canSend: () -> Bool = { false }
    var prepareFocus: () -> Void = {}
    var onProgress: (Int) -> Void = { _ in }
    var onResult: (TapAction, Focus?) -> Void = { _, _ in }

    func reset(_ pace: Pace, changedDevice: Bool = false) {
        // A new receiver or a wake-up may expose only the tail of a triple.
        // Wait out one quiet interval before arming a physical source.
        if changedDevice || timed.deadline != nil || radio.clicks.deadline != nil {
            interruptedUntil = uptimeMS() + max(self.pace.rawValue, pace.rawValue) + 110
        }
        self.pace = pace
        pending?.cancel()
        focus = nil
        radioStart = nil
        lastSource = nil
        timed = Clicks(pace: pace)
        radio = RadioClicks(pace: pace)
        onProgress(0)
    }

    func cancel() {
        radioStart = nil
        if timed.deadline != nil { timed.interrupt(at: uptimeMS()) }
        if radio.clicks.deadline != nil { radio.interrupt() }
        pending?.cancel()
        focus = nil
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
            previewOnly = lastSource == .preview || !canSend()
            if !previewOnly { prepareFocus() }
            focus = previewOnly ? nil : Focus.current(since: arrived)
        }
        onProgress(clicks.count + (clicks.isDown ? 1 : 0))
        if clicks.deadline == nil { focus = nil }
    }

    private func finish(_ gesture: TapAction) {
        onProgress(0)
        onResult(gesture, previewOnly || !canSend() ? nil : focus)
        focus = nil
    }

    func receive(_ event: Radio.Signal, arrived: Int) {
        // Idle telemetry must not cancel clicks on the on-screen test button.
        if lastSource == .preview && timed.deadline != nil { return }
        begin(.bluetooth)
        if arrived < interruptedUntil {
            if case .button(true, _) = event { interruptedUntil = arrived + pace.rawValue + 110 }
            return
        }
        guard abs(uptimeMS() - arrived) < 170 else {
            reset(pace, changedDevice: true)
            return
        }
        let first = radio.clicks.deadline == nil
        if case .button(let pressed, let device) = event {
            if first && pressed { radioStart = (arrived, device) }
            // Even CRC-valid frames can arrive in a stale backlog. Do not
            // let a burst of old history stand in for a real quiet interval.
            if let start = radioStart, abs((arrived - start.host) - (device - start.device)) >= 170 {
                reset(pace, changedDevice: true)
                return
            }
        }
        if let result = radio.consume(event) {
            finish(result)
        } else {
            progress(radio.clicks, first: first, arrived: arrived)
        }
        if radio.clicks.deadline == nil { radioStart = nil }
    }

    func usb(_ pressed: Bool, at time: Int) {
        if lastSource == .preview && timed.deadline != nil { return }
        begin(.usb)
        if time < interruptedUntil {
            if pressed { interruptedUntil = time + pace.rawValue + 110 }
            return
        }
        guard abs(uptimeMS() - time) < 170 else { reset(pace, changedDevice: true); return }
        timedEdge(pressed, time)
    }

    func previewTap() {
        begin(.preview)
        let time = uptimeMS()
        timedEdge(true, time)
        timedEdge(false, time)
    }

    private func timedEdge(_ pressed: Bool, _ time: Int) {
        pending?.cancel()
        let first = timed.deadline == nil
        timed.update(pressed: pressed, at: time)
        progress(timed, first: first, arrived: time)
        guard let deadline = timed.deadline else { return }
        pending = Task { [weak self] in
            // Let queued USB input stamped just before the deadline run first.
            do { try await Task.sleep(for: .milliseconds(max(1, deadline + 18 - uptimeMS()))) } catch { return }
            guard let self, !Task.isCancelled else { return }
            if let result = self.timed.resolve(at: uptimeMS()) { self.finish(result) } else { self.cancel() }
        }
    }
}
