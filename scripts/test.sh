#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun swiftc -module-cache-path "$PWD/build/modules" Sources/Safari.swift Sources/Route.swift Tests/Validation.swift -o build/validation
./build/validation
xcrun swiftc -module-cache-path "$PWD/build/modules" -typecheck Sources/*.swift
plutil -lint Info.plist
