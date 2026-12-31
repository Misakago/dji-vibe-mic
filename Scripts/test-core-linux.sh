#!/bin/bash
# Exercise the production protocol, gestures and LC3 codec with Swift 6.2+.
# The menu app, Core Graphics shortcuts and HAL delivery require macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
stage="$(mktemp -d "$PWD/build/core.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
ln -s "$PWD/Sources" "$PWD/Tests" "$PWD/Vendor" "$PWD/Docs" "$stage/"

# Compile the actual recognizer with a fail-fast stub. Only the deterministic
# replays run here. Any attempt to query the frontmost app must fail the test.
mkdir "$stage/Replay" "$stage/ReplayTests"
ln -s "$PWD/Sources/MenuApp"/{BeatTimeline,Interaction}.swift "$stage/Replay/"
ln -s "$PWD/Tests/MenuAppTests"/{ReconnectTests,ReceiverPracticeTests}.swift "$stage/ReplayTests/"
cat > "$stage/Replay/Platform.swift" <<'SWIFT'
import Foundation
nonisolated func uptimeMS() -> Int { Int(ProcessInfo.processInfo.systemUptime * 1000) }
enum DeliveryStatus { case window }
// The replay cannot create a real dictation session or take a focus snapshot.
enum DictationSession: Equatable {}
struct Focus {
    static func current(since: Int?, blocked: (DeliveryStatus) -> Void) -> Focus? {
        fatalError("Unexpected focus access during replay")
    }
    static func releasePendingKeys() {}
}
SWIFT

cat > "$stage/Package.swift" <<'SWIFT'
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PortableCore",
    platforms: [.macOS(.v13)],
    targets: [
        .target(
            name: "LC3", path: "Vendor/liblc3",
            exclude: ["src/makefile.mk", "src/meson.build", "LICENSE", "UPSTREAM.txt"],
            sources: ["src"], publicHeadersPath: "include",
            cSettings: [.headerSearchPath("src")]
        ),
        .target(name: "MicAudio", dependencies: ["LC3"]),
        .target(name: "RemoteCore", dependencies: ["MicAudio"], exclude: ["Shortcut.swift"]),
        .target(
            name: "MenuApp", dependencies: ["RemoteCore"], path: "Replay",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "ReplayTests", dependencies: ["MenuApp", "RemoteCore", "RadioFixtures"], path: "ReplayTests"
        ),
        .target(name: "RadioFixtures", dependencies: ["LC3"], path: "Tests/RadioFixtures"),
        .testTarget(
            name: "RemoteCoreTests", dependencies: ["RemoteCore", "RadioFixtures", "LC3", "MicAudio"],
            exclude: ["ShortcutTests.swift"]
        ),
    ],
    cLanguageStandard: .c11
)
SWIFT
swift test --package-path "$stage" --no-parallel "$@"
