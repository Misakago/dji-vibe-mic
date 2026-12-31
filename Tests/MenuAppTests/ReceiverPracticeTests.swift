import Foundation
import RemoteCore
import Testing
@testable import MenuApp

private struct ReceiverFixtures: Decodable {
    let version: Int
    let cases: [Scenario]

    struct Scenario: Decodable {
        let id: String
        let events: [Event]
        let downMs, upMs, practiceMs: [Int]
    }

    struct Event: Decodable {
        enum Kind: String, Decodable { case connect, disconnect, report }
        let ms: Int
        let kind: Kind
        let usages: [UInt32]?
        let delayMs: Int?
    }
}

@MainActor @Test func sharedReceiverPractice() throws {
    // The Linux replay target symlinks this test into a temporary package.
    let url = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("ReceiverPractice/cases.json")
    let fixtures = try JSONDecoder().decode(ReceiverFixtures.self, from: Data(contentsOf: url))
    try #require(fixtures.version == 1)
    try #require(!fixtures.cases.isEmpty)
    try #require(Set(fixtures.cases.map(\.id)).count == fixtures.cases.count)
    for scenario in fixtures.cases {
        try #require(!scenario.events.isEmpty, "\(scenario.id)")
        try replay(scenario)
    }
}

@MainActor private func replay(_ scenario: ReceiverFixtures.Scenario) throws {
    final class Clock { var ms = 0 }
    let clock = Clock()
    let input = Interaction(now: { clock.ms })
    defer { input.cancel() }
    var downs = [Int](), ups = [Int](), pulses = [Int]()
    input.practicing = true
    input.canSend = {
        Issue.record("Practice checked shortcut access")
        return false
    }
    input.onPhysicalPracticePress = { link in
        #expect(link == .usb)
        pulses.append(clock.ms)
    }
    input.onResult = { _, _ in Issue.record("Unexpected action during receiver replay") }

    var shutter = Shutter()
    var active = Set<UInt32>()
    var connected = false
    var previousMs = 0
    for event in scenario.events {
        let delay = event.delayMs ?? 0
        try #require(delay >= 0 && event.ms >= previousMs, "\(scenario.id)")
        try #require(event.ms + delay >= clock.ms, "\(scenario.id)")
        previousMs = event.ms
        clock.ms = event.ms + delay
        switch event.kind {
        case .connect, .disconnect:
            let attaching = event.kind == .connect
            try #require(connected != attaching && event.usages == nil, "\(scenario.id)")
            connected = attaching
            active.removeAll()
            shutter = Shutter()
            input.reset(.normal, changedDevice: true)
            #expect(!input.isPending, "\(scenario.id)")
        case .report:
            try #require(connected, "\(scenario.id)")
            let next = Set(try #require(event.usages, "\(scenario.id)"))
            // Apply all assertions before removals. An atomic E9/EA swap
            // in one snapshot must not introduce a synthetic release.
            for usage in Array(next) + active.subtracting(next) {
                if let down = shutter.edge(page: 0x0c, usage: usage, pressed: next.contains(usage)) {
                    if down { downs.append(event.ms) } else { ups.append(event.ms) }
                    input.usb(down, at: event.ms)
                }
            }
            active = next
        }
    }
    #expect(downs == scenario.downMs, "\(scenario.id)")
    #expect(ups == scenario.upMs, "\(scenario.id)")
    #expect(pulses == scenario.practiceMs, "\(scenario.id)")
}
