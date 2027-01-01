import AppKit
import RemoteCore
import Testing
@testable import MenuApp

@MainActor @Test func dictationSoundsRequireOptInAndPersistIndependentlyOfDictationOnly() throws {
    let domain = "dictation-sounds." + UUID().uuidString
    let defaults = try #require(UserDefaults(suiteName: domain))
    defer { defaults.removePersistentDomain(forName: domain) }

    let fresh = Hub(defaults: defaults)
    #expect(!fresh.dictationSounds)
    fresh.dictationOnly = true
    let upgraded = Hub(defaults: defaults)
    #expect(upgraded.dictationOnly && !upgraded.dictationSounds)
    upgraded.dictationSounds = true
    upgraded.dictationOnly = false
    let restored = Hub(defaults: defaults)
    #expect(restored.dictationSounds && !restored.dictationOnly)
    restored.dictationSounds = false
    #expect(!Hub(defaults: defaults).dictationSounds)
}

@MainActor @Test func dictationCuesFollowConfirmedCaptureNotRepeatedRouteUpdates() async throws {
    let sounds = DictationSounds()
    var audio = AudioRoutes.Snapshot(virtualID: 77, virtualWritable: true, virtualRunning: true, component: .ready)
    var cues: [DictationSounds.Cue] = []
    var visible = false
    func update() {
        sounds.update(audio, session: { _ in
            guard visible else { return nil }
            return DictationSession(client: 1, device: 77, sample: .init(bar: 2, input: .virtual, running: true))
        }, play: { cues.append($0) })
    }
    update()
    await Task.yield()
    #expect(cues.isEmpty)
    visible = true
    for _ in 0..<50 {
        if !cues.isEmpty { break }
        try await Task.sleep(for: .milliseconds(10))
    }
    update()
    await Task.yield()
    audio.virtualRunning = false
    update()
    update()
    #expect(cues == [.start, .stop])
}

@MainActor @Test func cancelledDictationCueDoesNotFireAfterCaptureEnds() async throws {
    let sounds = DictationSounds()
    var audio = AudioRoutes.Snapshot(virtualID: 77, virtualWritable: true, virtualRunning: true, component: .ready)
    var cues: [DictationSounds.Cue] = []
    var visible = false
    sounds.update(audio, session: { _ in
        guard visible else { return nil }
        return DictationSession(client: 1, device: 77, sample: .init(bar: 2, input: .virtual, running: true))
    }, play: { cues.append($0) })
    await Task.yield()
    audio.virtualRunning = false
    sounds.update(audio, play: { cues.append($0) })
    visible = true
    try await Task.sleep(for: .milliseconds(120))
    #expect(cues.isEmpty)
}

@MainActor @Test func dictationCheckNeverInjectsAnEditOrBareKey() {
    #expect(DictationCheck.canAutomate(.standard(.dictate)))
    #expect(DictationCheck.canAutomate(Shortcut(1, [.maskControl, .maskAlternate])))
    for shortcut in [Shortcut.standard(.send), .standard(.undo), Shortcut(36, [.maskAlternate, .maskControl]),
                     Shortcut(63), Shortcut(63, doubleTap: true), Shortcut(55, doubleTap: true),
                     Shortcut(12, .maskCommand), Shortcut(51), Shortcut(2)] {
        #expect(!DictationCheck.canAutomate(shortcut))
    }
}

@MainActor @Test func unrelatedCaptureAndWindowAloneDoNotConfirmCodex() {
    #expect(!DictationSample(bar: nil, input: .idle, running: false).busy)
    for sample in [
        DictationSample(bar: nil, input: .virtual, running: true),
        DictationSample(bar: nil, input: .other, running: false),
        DictationSample(bar: 7, input: .idle, running: false),
        DictationSample(bar: 7, input: .idle, running: true),
        DictationSample(bar: 7, input: .virtual, running: false),
        DictationSample(bar: 7, input: .ambiguous, running: true),
        DictationSample(bar: 7, input: .other, running: true),
    ] {
        #expect(sample.busy)
        var evidence = DictationEvidence()
        for _ in 0...2 {
            #expect(evidence.observe(sample) == true)
            evidence.wrote(0.5)
        }
        #expect(!evidence.reading && !evidence.passed && evidence.writes == 0)
        #expect(!evidence.mayStop(now: sample, automatic: true, uninterrupted: true))
    }
}

@MainActor @Test func onlyFreshSignalDuringConfirmedCapturePasses() {
    var evidence = DictationEvidence()
    let live = DictationSample(bar: 42, input: .virtual, running: true)
    evidence.wrote(0.5)
    #expect(evidence.observe(live) == true)
    evidence.wrote(0.5)
    #expect(!evidence.reading)
    #expect(evidence.observe(live) == true)
    #expect(evidence.reading && evidence.writes == 0 && !evidence.signal)
    evidence.wrote(.nan)
    evidence.wrote(0.4)
    evidence.wrote(0)
    evidence.wrote(0.2)
    #expect(!evidence.signal && evidence.writes == 3)
    evidence.wrote(0.4)
    #expect(evidence.passed)
    #expect(evidence.mayStop(now: live, automatic: true, uninterrupted: true))
    #expect(!evidence.mayStop(now: live, automatic: false, uninterrupted: true))
    #expect(!evidence.mayStop(now: live, automatic: true, uninterrupted: false))
    for stale in [
        DictationSample(bar: 42, input: .idle, running: false),
        DictationSample(bar: 42, input: .other, running: true),
        DictationSample(bar: nil, input: .virtual, running: true),
        DictationSample(bar: 43, input: .virtual, running: true),
    ] {
        #expect(evidence.observe(stale) == false)
        #expect(!evidence.mayStop(now: stale, automatic: true, uninterrupted: true))
    }
}

@MainActor @Test func codexBarMustBeAtTheBottomOfItsOwnScreen() {
    let screen = CGRect(x: -1440, y: 0, width: 1440, height: 900)
    let visible = CGRect(x: -1440, y: 40, width: 1440, height: 830)
    let bar = CGRect(x: -1080, y: 664, width: 720, height: 180)
    #expect(BeatPlacement.capsule(bar, visible: visible, screen: screen, top: 900) != nil)
    for wrong in [bar.offsetBy(dx: 90, dy: 0), bar.offsetBy(dx: 0, dy: -200),
                  CGRect(x: -918, y: 816, width: 397, height: 28)] {
        #expect(BeatPlacement.capsule(wrong, visible: visible, screen: screen, top: 900) == nil)
    }
}

@MainActor @Test func automaticTestWaitsThreeSecondsThenVerifiesSlowTeardownWithoutRetoggling() {
    let live = DictationSample(bar: 7, input: .virtual, running: true)
    let idle = DictationSample(bar: nil, input: .idle, running: true) // another client remains
    var run = DictationTimeline()
    var posts = 0
    func step(_ sample: DictationSample?, _ time: Int) -> DictationTimeline.Step {
        run.advance(sample, elapsed: time, automatic: true, requestStop: false, uninterrupted: true) {
            posts += 1
            return true
        }
    }
    for time in stride(from: 200, through: 3000, by: 200) {
        #expect(step(live, time) == .listening)
        run.wrote(0.1)
    }
    #expect(posts == 0 && run.evidence.passed)
    #expect(step(live, 3200) == .stopping)
    #expect(posts == 1)
    for time in stride(from: 3400, through: 7200, by: 200) {
        #expect(step(live, time) == .stopping)
    }
    #expect(step(idle, 7400) == .stopping)
    #expect(step(nil, 7600) == .stopping)
    #expect(step(idle, 7800) == .stopping)
    #expect(step(idle, 8000) == .stopping)
    #expect(step(idle, 8200) == .stopped)
    #expect(posts == 1)
}

@MainActor @Test func stopCanWaitForTransientAttributionOrModifierButNeverPostTwice() {
    var run = DictationTimeline()
    let live = DictationSample(bar: 7, input: .virtual, running: true)
    let unknown = DictationSample(bar: 7, input: .ambiguous, running: true)
    var attempts = 0
    for time in stride(from: 200, through: 2000, by: 200) {
        _ = run.advance(time == 800 ? unknown : live, elapsed: time, automatic: true,
                        requestStop: time >= 800, uninterrupted: true) {
            attempts += 1
            #expect(time == 1200 || time == 1400)
            return attempts == 2
        }
    }
    #expect(attempts == 2 && run.stopPosted)
    #expect(run.advance(live, elapsed: 9400, automatic: true, requestStop: true,
                        uninterrupted: true, post: { Issue.record("duplicate toggle"); return true }) == .uncertain)
}

@MainActor @Test func manualStopOrDifferentSessionCannotStartAnotherDictation() {
    let live = DictationSample(bar: 1, input: .virtual, running: true)
    for replacement in [DictationSample(bar: 2, input: .virtual, running: true),
                        DictationSample(bar: nil, input: .idle, running: false),
                        DictationSample(bar: 1, input: .idle, running: false)] {
        var run = DictationTimeline()
        for time in stride(from: 200, through: 7400, by: 200) {
            _ = run.advance(time == 1000 ? replacement : live, elapsed: time,
                            automatic: true, requestStop: false, uninterrupted: true) {
                Issue.record("must not toggle after losing session continuity")
                return true
            }
        }
    }
    for automatic in [false, true] {
        var run = DictationTimeline()
        for time in stride(from: 200, through: 14000, by: 200) {
            _ = run.advance(live, elapsed: time, automatic: automatic,
                            requestStop: false, uninterrupted: !automatic) {
                Issue.record("must not toggle a manual or interrupted session")
                return true
            }
        }
        #expect(!run.stopPosted)
    }
}

@MainActor @Test func greenTestCanStopAfterOneIncompleteSampleWithoutReopening() {
    let live = DictationSample(bar: 11, input: .virtual, running: true)
    for gap in [DictationSample(bar: 11, input: .idle, running: true),
                DictationSample(bar: 11, input: .ambiguous, running: true),
                DictationSample(bar: nil, input: .virtual, running: true)] {
        var run = DictationTimeline()
        var posts = 0
        for time in stride(from: 200, through: 5000, by: 200) {
            _ = run.advance(time == 3200 ? gap : live, elapsed: time, automatic: true,
                            requestStop: false, uninterrupted: true) {
                posts += 1
                #expect(time == 3600)
                return true
            }
            run.wrote(0.4)
        }
        #expect(run.evidence.passed && posts == 1 && run.stopPosted)
    }
}

@MainActor @Test func interruptedCaptureMustNotBeStoppedOnReappearance() {
    let live = DictationSample(bar: 11, input: .virtual, running: true)
    var run = DictationTimeline()
    for time in stride(from: 200, through: 5000, by: 200) {
        let sample = (1000...2000).contains(time) ? DictationSample(bar: 11, input: .idle, running: true) : live
        _ = run.advance(sample, elapsed: time, automatic: true, requestStop: false, uninterrupted: true) {
            Issue.record("must not take ownership of a later recording")
            return true
        }
    }
    #expect(run.stopBlock == "session" && !run.stopPosted)
}

@MainActor @Test func delayedKeyCountDoesNotLatchTheThreeSecondTestOpen() {
    for level in [Float.zero, 0.3] {
        for change in [0, 200, 400, 600, 800] {
            var keys = TestKeyActivity()
            var run = DictationTimeline()
            var posts: [Int] = []
            for time in stride(from: 0, through: 4200, by: 200) {
                let capture = time >= 200 && time < 3400
                let sample = DictationSample(bar: time < 3800 ? 7 : nil,
                    input: capture ? .virtual : .idle, running: capture)
                let step = run.advance(sample, elapsed: time, automatic: true, requestStop: false,
                    uninterrupted: keys.quiet(time >= change ? 11 : 10, at: time)) {
                        posts.append(time)
                        return true
                    }
                run.wrote(level)
                if time == 4200 { #expect(step == .stopped) }
            }
            #expect(posts == [3000])
            #expect(run.evidence.reading && run.evidence.writes > 0)
            #expect(run.evidence.signal == (level > 0))
        }
    }
}

@MainActor @Test func manualStopNearDeadlineIsNotToggledBackOn() {
    var keys = TestKeyActivity()
    var run = DictationTimeline()
    for time in stride(from: 0, through: 5200, by: 200) {
        let capture = time < 3600
        let sample = DictationSample(bar: time < 4400 ? 7 : nil, input: capture ? .virtual : .idle, running: capture)
        let step = run.advance(sample, elapsed: time, automatic: true, requestStop: false,
            uninterrupted: keys.quiet(time >= 2800 ? 11 : 10, at: time)) {
                Issue.record("A manual stop must not be repeated")
                return true
            }
        if time == 4800 { #expect(step == .stopped) }
    }
}
