import AppKit
import CoreAudio
import MicAudio
import Observation
import RemoteCore
import SwiftUI

/// Sample during a test, a physical press or a virtual input transition.
/// Window titles and pixels are never used.
struct DictationSample {
    let bar: CGWindowID?
    let input: CodexInput
    let running: Bool

    var busy: Bool { bar != nil || input != .idle || running }

    var matched: Bool { bar != nil && input == .virtual && running }

    static func read(app: NSRunningApplication, device: AudioDeviceID, requireBar: Bool = false) -> Self? {
        guard !app.isTerminated, let top = NSScreen.screens.first?.frame.maxY,
              let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                  kCGNullWindowID) as? [[String: Any]] else { return nil }
        let bars = info.compactMap { entry -> CGWindowID? in
            guard entry[kCGWindowOwnerPID as String] as? pid_t == app.processIdentifier,
                  entry[kCGWindowLayer as String] as? Int == 3,
                  let bounds = entry[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds),
                  NSScreen.screens.contains(where: {
                      BeatPlacement.capsule(rect, visible: $0.visibleFrame, screen: $0.frame, top: top) != nil
                  }) else { return nil }
            return entry[kCGWindowNumber as String] as? CGWindowID
        }
        guard bars.count <= 1, !requireBar || !bars.isEmpty,
              let running = try? AudioHardwareDevice(id: device).isRunningInAProcess
        else { return nil }
        return Self(bar: bars.first, input: CodexInput.inspect(app, device: device), running: running)
    }
}

/// A shortcut toggles dictation. Only a live bar and its owner's capture
/// together can turn a single press into Stop, even during silence.
struct DictationSession: Equatable {
    let client: pid_t
    let device: AudioDeviceID
    let bar: CGWindowID

    init?(client: pid_t, device: AudioDeviceID, sample: DictationSample) {
        guard client > 0, device != kAudioObjectUnknown, sample.matched,
              let bar = sample.bar, bar != kCGNullWindowID else { return nil }
        self.client = client
        self.device = device
        self.bar = bar
    }

    static func current(_ audio: AudioRoutes.Snapshot) -> Self? {
        guard audio.inputReady, audio.runningKnown, audio.virtualRunning, let device = audio.virtualID else { return nil }
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: CodexSetup.bundleID)
            .filter { !$0.isTerminated }
        guard apps.count == 1, let app = apps.first,
              let sample = DictationSample.read(app: app, device: device, requireBar: true) else { return nil }
        return Self(client: app.processIdentifier, device: device, sample: sample)
    }
}

@MainActor
final class DictationSounds {
    enum Cue: String {
        case start = "dt-begin", stop = "dt-confirm"

        func load() -> NSSound? {
            let path = "/System/Library/PrivateFrameworks/AssistantServices.framework/Resources/\(rawValue).caf"
            return NSSound(contentsOfFile: path, byReference: false)
        }
    }

    private var device: AudioDeviceID?
    private var listening = false
    private var pending: Task<Void, Never>?
    private var sound: NSSound?

    func update(
        _ audio: AudioRoutes.Snapshot?,
        session: @escaping @MainActor (AudioRoutes.Snapshot) -> DictationSession? = DictationSession.current,
        play: ((Cue) -> Void)? = nil
    ) {
        guard let audio, audio.inputReady, audio.runningKnown, let id = audio.virtualID else {
            reset()
            return
        }
        if device != id { reset() }
        guard audio.virtualRunning else {
            if listening { emit(.stop, play) }
            reset()
            return
        }
        guard device == nil else { return }
        device = id
        // Core Audio may report capture before the dictation bar appears.
        pending = Task { [weak self] in
            for attempt in 0..<10 {
                if attempt > 0 {
                    do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                }
                guard !Task.isCancelled, let self else { return }
                if session(audio) != nil {
                    listening = true
                    emit(.start, play)
                    return
                }
            }
        }
    }

    private func reset() {
        pending?.cancel()
        pending = nil
        device = nil
        listening = false
    }

    private func emit(_ cue: Cue, _ play: ((Cue) -> Void)?) {
        if let play { return play(cue) }
        sound?.stop()
        sound = cue.load()
        sound?.play()
    }
}

/// Evidence must overlap within one session. Activity of the virtual device alone
/// cannot identify its client, and successful silent writes are not a signal.
struct DictationEvidence {
    private(set) var bar: CGWindowID?
    private(set) var reading = false
    private(set) var virtualActive = false
    private(set) var otherInput = false
    private(set) var writes = 0
    private(set) var signal = false
    private var collecting = false
    private var consecutive = 0
    private var last: DictationSample?
    var passed: Bool { reading && signal }

    mutating func observe(_ sample: DictationSample) -> Bool {
        if let bar, sample.bar != bar { return false }
        if let last, last.running && !sample.running { return false }
        if let last, last.input != .idle && sample.input == .idle { return false }
        if reading && !sample.matched { return false }
        bar = sample.bar
        if sample.matched && last?.matched == true { reading = true }
        virtualActive = virtualActive || sample.running
        if sample.bar != nil && sample.input == .other { otherInput = true }
        collecting = reading && sample.matched
        last = sample
        return true
    }

    mutating func wrote(_ level: Float) {
        guard collecting, level.isFinite else { return }
        writes += 1
        consecutive = level > 0 ? consecutive + 1 : 0
        if consecutive >= 2 { signal = true }
    }

    // The same bar and capture session must still be live. Never toggle
    // on a timer alone, on stale UI during transcription, or on manual tests.
    func mayStop(now: DictationSample, automatic: Bool, uninterrupted: Bool) -> Bool {
        guard automatic, uninterrupted, let bar, now.bar == bar, let last,
              last.bar == bar, last.input == now.input, last.running == now.running else { return false }
        return (reading && now.matched) || (otherInput && now.input == .other && !now.running)
    }
}

/// A counter is not evidence that a particular shortcut was pressed. Its
/// update can even arrive after recording has begun. Let a possible manual
/// toggle settle, then re-check bar and input ownership before acting.
struct TestKeyActivity {
    private var count: UInt32?
    private var quietAt = 0

    mutating func quiet(_ current: UInt32, at now: Int) -> Bool {
        if let count, count != current { quietAt = now + 1200 }
        count = current
        return now >= quietAt
    }
}

/// The shortcut is a toggle, not an idempotent stop command. Dispatch it at
/// most once for a continuous capture, then *observe* teardown independently.
struct DictationTimeline {
    enum Step: Equatable { case waiting, listening, stopping, stopped, noSession, uncertain }
    private(set) var evidence = DictationEvidence()
    private(set) var stopPosted = false
    private var observed = false
    private var lostSession = false
    private var startedAt: Int?
    private var stopRequestedAt: Int?
    private var idleSamples = 0
    private var stable = 0
    private var gaps = 0
    private(set) var stopBlock = "none"

    mutating func wrote(_ level: Float) {
        if !lostSession && !stopPosted && gaps == 0 { evidence.wrote(level) }
    }

    mutating func advance(_ sample: DictationSample?, elapsed: Int, automatic: Bool,
                          requestStop: Bool, uninterrupted: Bool, post: () -> Bool) -> Step {
        if let sample {
            observed = observed || sample.bar != nil || sample.input != .idle
            // Other consumers can keep the virtual device running after Codex exits.
            idleSamples = sample.bar == nil && sample.input == .idle ? idleSamples + 1 : 0
            if observed && idleSamples >= 3 { return .stopped }
            if !stopPosted && !lostSession {
                // WindowServer and Core Audio are sampled separately. A brief
                // missing observation from one must not permanently disarm
                // stopping while the other still identifies this capture.
                let sameBar = sample.bar != nil && sample.bar == evidence.bar
                let incomplete = evidence.reading && sample.running &&
                    ((sameBar && (sample.input == .idle || sample.input == .ambiguous)) ||
                     (sample.bar == nil && sample.input == .virtual))
                if incomplete {
                    gaps += 1
                    stable = 0
                    if gaps > 4 { lostSession = true }
                } else if evidence.observe(sample) {
                    gaps = 0
                    let live = evidence.mayStop(now: sample, automatic: automatic, uninterrupted: uninterrupted)
                    stable = live ? stable + 1 : 0
                    if startedAt == nil && sample.bar != nil { startedAt = elapsed }
                } else {
                    lostSession = true
                }
            }
        } else {
            gaps += 1
            if gaps > 4 && observed { lostSession = true }
            stable = 0
            idleSamples = 0
        }

        let deadline = automatic ? (startedAt.map { $0 + 3000 } ?? 6000) : 12000
        if !observed && elapsed >= deadline && idleSamples >= 3 { return .noSession }
        if stopRequestedAt == nil && (requestStop || elapsed >= deadline || lostSession) {
            stopRequestedAt = elapsed
        }
        guard let requested = stopRequestedAt else { return startedAt == nil ? .waiting : .listening }
        guard elapsed - requested < 8000 else { return .uncertain }
        if stopPosted { return .stopping }
        if !automatic { stopBlock = "manual" }
        else if !uninterrupted { stopBlock = "keyboard" }
        else if lostSession { stopBlock = "session" }
        else if stable < 2 { stopBlock = "pending" }
        else if let sample, evidence.mayStop(now: sample, automatic: true, uninterrupted: true) {
            if post() {
                stopBlock = "none"
                stopPosted = true
                stopRequestedAt = elapsed
            } else {
                stopBlock = "postGuard"
            }
        }
        return .stopping
    }
}

@Observable final class DictationCheck {
    enum Phase { case idle, closed, unavailable, busy, paused, source, waiting, manual, listening, stopping, finished, interrupted }
    private(set) var phase = Phase.idle
    private(set) var evidence = DictationEvidence()
    private(set) var needsStop = false
    private(set) var automatic = false
    private var keys = ""
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var session = DictationTimeline()
    @ObservationIgnored private var stopRequested = false
    private(set) var stopped = false

    func requestStop() {
        guard active, automatic else { return }
        stopRequested = true
        phase = .stopping
    }
    var active: Bool { [.waiting, .manual, .listening, .stopping].contains(phase) }

    static func canAutomate(_ shortcut: Shortcut) -> Bool {
        // Only Ctrl-Option + a letter. Never inject Return, editing keys,
        // or application/system commands during setup.
        shortcut.flags == [.maskControl, .maskAlternate] &&
            [0,1,2,3,4,5,6,7,8,9,11,12,13,14,15,16,17,31,32,34,35,37,38,40,45,46].contains(shortcut.key)
    }

    func wrote(_ level: Float) {
        if active { session.wrote(level) }
    }

    func dismiss() {
        guard !active else { return }
        phase = .idle
        stopped = false
        needsStop = false
        evidence = DictationEvidence()
    }

    func leaveTest() {
        if automatic { requestStop() } else { interrupt() }
    }

    func interrupt() {
        guard active else { return }
        evidence = session.evidence
        task?.cancel()
        complete()
        needsStop = automatic || evidence.bar != nil
        phase = .interrupted
    }

    @ObservationIgnored private var onEnd: (() -> Void)?

    private func complete() {
        task = nil
        onEnd?()
        onEnd = nil
    }

    func start(_ hub: Hub, onEnd: @escaping () -> Void) {
        guard !active else { return }
        dismiss()
        session = DictationTimeline()
        stopped = false
        stopRequested = false
        automatic = false
        let shortcut = hub.bindings[.dictate]
        keys = shortcut.keycaps.joined()
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: CodexSetup.bundleID)
            .filter { !$0.isTerminated }
        guard let app = apps.first else { phase = .closed; return }
        guard apps.count == 1, hub.audio.inputReady, let device = hub.audio.virtualID,
              let baseline = DictationSample.read(app: app, device: device) else { phase = .unavailable; return }
        guard !baseline.busy, !hub.audio.virtualRunning else { phase = .busy; return }
        guard !hub.paused else { phase = .paused; return }
        guard hub.link == .bluetooth || (hub.preference != .bluetooth && hub.usbAttached &&
            hub.audio.receiver != nil && hub.microphoneAllowed) else { phase = .source; return }

        self.onEnd = onEnd
        automatic = Focus.postTest(shortcut, in: hub.settingsWindow)
        phase = automatic ? .waiting : .manual
        let start = uptimeMS()
        task = Task { [weak self, weak hub] in
            var keys = TestKeyActivity()
            var previous = start
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                guard !Task.isCancelled, let self, let hub, self.active else { return }
                let sample = DictationSample.read(app: app, device: device)
                let now = uptimeMS()
                guard now - previous < 1000, hub.audio.virtualID == device, hub.audio.inputReady else {
                    self.interrupt()
                    return
                }
                previous = now
                let keysDown = CGEventSource.counterForEventType(.hidSystemState, eventType: .keyDown)
                let quiet = keys.quiet(keysDown, at: now)
                let next = self.session.advance(sample, elapsed: now - start, automatic: self.automatic,
                    requestStop: self.stopRequested, uninterrupted: quiet) {
                    guard CGEventSource.counterForEventType(.hidSystemState, eventType: .keyDown) == keysDown else { return false }
                    return Focus.postTest(shortcut, in: hub.settingsWindow)
                }
                let result = self.session.evidence
                if self.evidence.bar != result.bar || self.evidence.reading != result.reading
                    || self.evidence.signal != result.signal {
                    self.evidence = result
                }
                switch next {
                case .waiting: break
                case .listening: self.phase = .listening
                case .stopping: self.phase = .stopping
                case .stopped, .noSession, .uncertain:
                    self.evidence = result
                    self.stopped = next == .stopped
                    self.needsStop = next == .uncertain
                    self.phase = .finished
                    self.complete()
                    return
                }
            }
        }
    }

    func message(_ hub: Hub) -> String {
        switch phase {
        case .idle: return ""
        case .closed: return localized("请打开 Codex 桌面端，再试一次。")
        case .unavailable: return hub.audio.inputReady ? localized("无法确认听写状态，请只保留一个 Codex 实例后重试。") : hub.audioHint
        case .busy: return localized("听写条仍在显示或麦克风已被占用。请结束当前录音后重试。")
        case .source:
            if hub.preference != .bluetooth && hub.usbAttached && !hub.microphoneAllowed { return hub.audioHint }
            return localized("请先连接 DJI 发射器或 USB 接收器。")
        case .paused: return localized("请先启动监听，再测试听写。")
        case .waiting: return localized("已发送 \(keys)，正在等待听写条…")
        case .manual: return Focus.authorized && !Self.canAutomate(hub.bindings[.dictate])
            ? localized("此组合键仅手动测试。请按 \(keys) 开始听写。")
            : localized("无法自动发键。请用键盘按 \(keys) 开始听写。")
        case .listening: return automatic ? localized("保持窗口在前，轻触麦克风。约 3 秒后自动结束。")
            : localized("已唤醒。轻触麦克风检查电平，再按 \(keys) 结束。")
        case .stopping: return localized("正在确认听写已结束…")
        case .interrupted: return localized("检测已中断。请保持设备连接和设置窗口在前。")
        case .finished:
            if evidence.bar == nil && !automatic && !evidence.virtualActive {
                return localized("未检测到听写。请重试并按 \(keys)，或查看「诊断」中的发键权限。")
            }
            if evidence.bar == nil {
                return localized("未检测到听写条。请核对「全局听写 → 单击快捷键」是否为 \(keys)。")
            }
            if !evidence.reading {
                if evidence.virtualActive && !evidence.otherInput {
                    return localized("虚拟麦克风有活动，但无法确认来自 Codex。请关闭其他录音后重试。")
                }
                return localized("未确认 Codex 读取虚拟输入。请在「语音 → 麦克风」选择「\(VM_DEVICE_NAME) (Virtual)」。")
            }
            if evidence.passed && stopped { return localized("测试通过，听写已结束。") }
            if needsStop && automatic {
                return session.stopPosted ? localized("已发出结束快捷键，未确认听写停止。") : localized("未发出结束快捷键。")
            }
            if evidence.passed { return localized("已确认 Codex 读取虚拟麦克风，且有音频信号。") }
            if stopped && evidence.writes > 0 { return localized("听写已结束。虚拟输入已收到音频帧，未检测到声音。") }
            if evidence.writes > 0 { return localized("音频已送达，电平过低。请检查静音，轻触麦克风后重试。") }
            if hub.usbAttached && !hub.microphoneAllowed && hub.link != .bluetooth { return hub.audioHint }
            return localized("没有收到音频帧。请检查 DJI 连接并重新连接。")
        }
    }

    var summary: String {
        guard phase != .idle else { return "" }
        let status = [evidence.bar != nil, evidence.reading, evidence.signal].map { $0 ? "yes" : "-" }
        return " · check \(phase) bar/input/signal " + status.joined(separator: "/") + " stopPosted \(session.stopPosted) block \(session.stopBlock) ended \(stopped)"
    }

    var reminder: String { localized("仅当听写仍在进行时，按 \(keys) 结束。") }
}

struct DictationResult: View {
    let hub: Hub
    private var check: DictationCheck { hub.dictation }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                if check.active || check.phase == .finished || check.phase == .interrupted {
                    stage("听写条", check.evidence.bar != nil, firstMissing: true)
                    stage("虚拟输入", check.evidence.reading, firstMissing: check.evidence.bar != nil)
                    stage("音频信号", check.evidence.signal, firstMissing: check.evidence.reading)
                } else {
                    Text(check.message(hub)).foregroundStyle(.secondary)
                }
                Spacer()
                if check.active {
                    ProgressView().controlSize(.small)
                } else {
                    Button { check.dismiss() } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("完成")
                }
            }
            if check.active || check.phase == .finished || check.phase == .interrupted {
                Text(check.message(hub)).foregroundStyle(.secondary)
            }
            if check.needsStop { Text(check.reminder).fontWeight(.medium) }
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 9)
    }

    private func stage(_ name: LocalizedStringKey, _ passed: Bool, firstMissing: Bool) -> some View {
        let failed = !passed && firstMissing && check.phase == .finished
        return HStack(spacing: 4) {
            Image(systemName: passed ? "checkmark.circle.fill" : failed ? "exclamationmark.circle.fill" : "circle")
                .foregroundStyle(passed ? Color.green : failed ? Color.orange : Color.secondary)
            Text(name)
        }.accessibilityElement(children: .combine)
    }
}
