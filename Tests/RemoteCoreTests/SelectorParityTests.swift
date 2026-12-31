import Foundation
import RemoteCore
import Testing

private struct SelectorCase: Decodable {
    let id: String
    let secondDownMs: Int?
    let expected: String
    let direct, interruptBeforeRelease: Bool?
    let order: [Int]?
    let holdMs: Int?
}

@Test func selectorParityWithMicMini() throws {
    let url = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Interaction/selector.json")
    let cases = try JSONDecoder().decode([SelectorCase].self, from: Data(contentsOf: url))
    try #require(cases.count >= 15 && Set(cases.map(\.id)).count == cases.count)
    let names: [TapAction: String] = [.dictate: "dictate", .send: "send", .undo: "undo"]
    for item in cases {
        let order = BeatOrder.restored(item.order, upgrading: false)
        #expect(order.stored == (item.order ?? [1, 2, 3]), "\(item.id)")
        var clicks = Clicks(pace: .normal, order: order)
        clicks.update(pressed: true, at: 0, directDictation: item.direct ?? false)
        clicks.update(pressed: false, at: 1)
        if let down = item.secondDownMs {
            #expect(clicks.resolve(at: down) == nil, "\(item.id)")
            clicks.update(pressed: true, at: down)
            if item.interruptBeforeRelease == true { clicks.interrupt(at: down) }
            clicks.update(pressed: false, at: down + (item.holdMs ?? 1))
        }
        let due = clicks.deadline ?? 4000
        let result = clicks.resolve(at: due)
        #expect((result.flatMap { names[$0] } ?? "none") == item.expected, "\(item.id)")
        #expect(clicks.resolve(at: due + 1) == nil, "\(item.id)")
    }
}
