import Foundation
import Testing
import RemoteCore

@Test func defaultChords() {
    let bindings = Bindings()
    #expect(bindings[.dictate].strokes.map(\.key) == [59, 58, 2, 2, 58, 59])
    #expect(bindings[.send].strokes.map(\.key) == [36, 36])
    #expect(bindings[.undo].strokes.map(\.key) == [55, 6, 6, 55])
    for g in TapAction.allCases {
        let s = bindings[g].strokes
        #expect(s.last?.flags == [])
        #expect(s.filter(\.pressed).map(\.key) == s.filter { !$0.pressed }.reversed().map(\.key))
    }
}

@Test func customChordsRoundTrip() throws {
    var bindings = Bindings()
    #expect(bindings.assign(Shortcut(36), to: .dictate) == false)
    #expect(bindings.assign(Shortcut(0), to: .dictate) == false)
    #expect(bindings.assign(Shortcut(61), to: .dictate) == true)
    #expect(bindings.assign(Shortcut(36, .maskCommand), to: .send) == true)
    #expect(bindings.assign(Shortcut(6, [.maskShift, .maskCommand]), to: .undo) == true)
    #expect(bindings[.dictate].strokes.count == 2)
    #expect(bindings[.dictate].strokes.first?.flags == .maskAlternate)
    let data = try JSONEncoder().encode(bindings.stored)
    let loaded = try JSONDecoder().decode([TapAction: Shortcut].self, from: data)
    #expect(Bindings(loaded) == bindings)
    #expect(Bindings([.send: Shortcut(0)])[.send] == Shortcut.standard(.send))
}

@Test func doubleTapModifiersAreValidAndBalanced() {
    for (key, flag) in Shortcut.modifierKeys {
        let shortcut = Shortcut(key, doubleTap: true)
        #expect(shortcut.valid, "modifier key \(key) should allow double-tap")
        let strokes = shortcut.strokes
        #expect(strokes.count == 4)
        #expect(strokes.map(\.key) == [key, key, key, key])
        #expect(strokes.map(\.pressed) == [true, false, true, false])
        #expect(strokes.map(\.flags) == [flag, [], flag, []])
        #expect(strokes.allSatisfy { $0.modifier })
    }
}

@Test func invalidDoubleTapShortcutsAreRejected() {
    let invalid = [
        Shortcut(36, doubleTap: true),                       // Return
        Shortcut(49, doubleTap: true),                       // Space
        Shortcut(122, doubleTap: true),                      // F1
        Shortcut(0, doubleTap: true),                        // A
        Shortcut(6, .maskCommand, doubleTap: true),          // Cmd+Z
        Shortcut(63, .maskCommand, doubleTap: true),         // Fn with modifier
        Shortcut(55, .maskShift, doubleTap: true),           // Left Cmd with Shift
        Shortcut(57, doubleTap: true),                       // Caps Lock
        Shortcut(128, doubleTap: true),                      // Out of range
    ]
    for shortcut in invalid {
        #expect(!shortcut.valid)
        #expect(shortcut.strokes.isEmpty)
    }
    var bindings = Bindings()
    for shortcut in invalid {
        #expect(bindings.assign(shortcut, to: .dictate) == false)
    }
    #expect(Bindings([.dictate: Shortcut(36, doubleTap: true)])[.dictate] == Shortcut.standard(.dictate))
}

@Test func doubleTapCodableRoundTripAndLegacyCompatibility() throws {
    let legacy = Data(#"{"key":63,"modifiers":0}"#.utf8)
    let decodedLegacy = try JSONDecoder().decode(Shortcut.self, from: legacy)
    #expect(decodedLegacy == Shortcut(63))
    #expect(!decodedLegacy.doubleTap)

    let legacyChord = Data(#"{"key":2,"modifiers":786432}"#.utf8)
    let decodedChord = try JSONDecoder().decode(Shortcut.self, from: legacyChord)
    #expect(decodedChord == Shortcut(2, [.maskControl, .maskAlternate]))
    #expect(!decodedChord.doubleTap)

    let singleData = try JSONEncoder().encode(Shortcut(63))
    let singleObject = try #require(JSONSerialization.jsonObject(with: singleData) as? [String: Any])
    #expect(singleObject["doubleTap"] == nil)

    let doubleData = try JSONEncoder().encode(Shortcut(55, doubleTap: true))
    let doubleObject = try #require(JSONSerialization.jsonObject(with: doubleData) as? [String: Any])
    #expect(doubleObject["doubleTap"] as? Bool == true)
    #expect(try JSONDecoder().decode(Shortcut.self, from: doubleData) == Shortcut(55, doubleTap: true))

    var bindings = Bindings()
    #expect(bindings.assign(Shortcut(63, doubleTap: true), to: .dictate) == true)
    #expect(bindings.assign(Shortcut(63), to: .send) == true)
    #expect(bindings.assign(Shortcut(54, doubleTap: true), to: .undo) == true)
    #expect(bindings.assign(Shortcut(63, doubleTap: true), to: .send) == false)
    #expect(bindings.assign(Shortcut(55, doubleTap: true), to: .undo) == true)
    let encoded = try JSONEncoder().encode(bindings.stored)
    let loaded = try JSONDecoder().decode([TapAction: Shortcut].self, from: encoded)
    #expect(Bindings(loaded) == bindings)
}
