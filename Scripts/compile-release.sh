#!/bin/bash
# Compile the small, self-contained release graph once. The app and both
# build tools share the same deployment target and cold SDK module cache.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:?Missing staging directory}"
[[ "$out" == "$PWD"/build/app.* && -d "$out" ]] || exit 2
target=arm64-apple-macos26.0
# Homebrew already sandboxes this build. macOS refuses the nested sandbox that
# swiftc puts around Xcode's macro plugins. Only Apple's own macros are used.
swift_flags=(-target "$target" -swift-version 6 -disable-sandbox -O -whole-module-optimization -gnone
             -module-cache-path "$PWD/.build/ReleaseModules.noindex")
# A newer compiler can build against older SDKs that lack these declarations.
IFS=. read -r major minor _ <<< "${2:?Missing SDK version}"
if (( major >= 27 )); then swift_flags+=(-D DVM_SDK_27); fi
if (( major > 27 || (major == 27 && ${minor:-0} >= 3) )); then swift_flags+=(-D DVM_SDK_27_3); fi

# Use a new object directory per build. Wait for all children before the
# caller removes it, even if one of the compilers fails.
trap 'wait' EXIT
cp Scripts/Deploy.swift "$out/main.swift"
xcrun --sdk macosx swiftc "${swift_flags[@]}" "$out/main.swift" Sources/MenuApp/UpdateLease.swift -o "$out/Deploy" &
deploy=$!
xcrun --sdk macosx swiftc "${swift_flags[@]}" Scripts/Icon.swift -o "$out/Draw" &
art=$!
./Scripts/package-input.sh &
package=$!
# Prepare the media SDK interfaces while the SwiftUI and AppKit dependencies
# compile. A type check only populates this build's shared module cache.
printf '%s\n' 'import AVFoundation' 'import MetalKit' | \
    xcrun --sdk macosx swiftc "${swift_flags[@]}" -typecheck - &
media=$!
(
    src="$PWD"
    cd "$out"
    xcrun clang -target "$target" -std=c11 -O3 -I "$src/Vendor/liblc3/include" -I "$src/Vendor/liblc3/src" \
        -I "$src/Sources/MicAudio/include" -c "$src"/Vendor/liblc3/src/*.c "$src/Sources/MicAudio/MicAudio.c"
) &
audio=$!

xcrun --sdk macosx swiftc "${swift_flags[@]}" -parse-as-library -I Sources/MicAudio/include -module-name RemoteCore \
    -emit-module -emit-module-path "$out/RemoteCore.swiftmodule" -emit-object Sources/RemoteCore/*.swift \
    -o "$out/RemoteCore.o"
wait "$audio"
xcrun --sdk macosx swiftc "${swift_flags[@]}" -parse-as-library -I Sources/MicAudio/include -I "$out" -module-name MenuApp \
    -default-isolation MainActor -num-threads 6 Sources/MenuApp/*.swift "$out"/*.o \
    -framework CoreAudio -Xlinker -dead_strip -o "$out/dji-vibe-mic"
wait "$deploy"
wait "$art"
wait "$package"
wait "$media"
