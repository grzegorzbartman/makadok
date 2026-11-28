#!/bin/bash
# Runs the tests for the Spaces model and the bar layout. Every source file except the app's main.swift is built.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p build
sources=()
for file in src/*.swift; do [ "$file" = src/main.swift ] || sources+=("$file"); done
swiftc -target arm64-apple-macos27 -framework AppKit \
    -F "$(xcrun --show-sdk-path)/System/Library/PrivateFrameworks" -framework SkyLight \
    "${sources[@]}" tests/main.swift -o build/tests
build/tests
