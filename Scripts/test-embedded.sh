#!/bin/sh
# Runs Tests/Embedded with and without Embedded Swift and compares what both print.
#
# Needs Swift 6.4.4, its Swift SDK for WebAssembly, and the 'wasmkit' that comes with the toolchain.
set -eu
cd "$(dirname "$0")/../Tests/Embedded"
sdk=${SWIFT_SDK:-swift-6.4.4-RELEASE_wasm-embedded}

swift build --scratch-path .build/host
.build/host/debug/EmbeddedTests > .build/host.txt

swift build -c release --scratch-path .build/embedded --swift-sdk "$sdk"
wasmkit run .build/embedded/release/EmbeddedTests.wasm > .build/embedded.txt

diff .build/host.txt .build/embedded.txt
echo "$(wc -l < .build/host.txt) lines are the same with and without Embedded Swift."
