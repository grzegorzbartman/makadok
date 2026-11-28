#!/bin/bash
# Runs the tests for the code that turns window server data into the Spaces model.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p build
swiftc -target arm64-apple-macos27 -framework AppKit \
    -F "$(xcrun --show-sdk-path)/System/Library/PrivateFrameworks" -framework SkyLight \
    src/Spaces.swift src/Private.swift src/Config.swift tests/main.swift -o build/tests
build/tests
