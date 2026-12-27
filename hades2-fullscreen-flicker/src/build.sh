#!/bin/bash
# Rebuild libNoDirectDisplay.dylib from source (macOS, Xcode CLT, arm64).
set -euo pipefail
cd "$(dirname "$0")"
clang -dynamiclib -arch arm64 \
  -framework Cocoa -framework QuartzCore -framework CoreGraphics \
  -fobjc-arc \
  -o ../libs/libNoDirectDisplay.dylib NoDirectDisplay.m
codesign --force --sign - ../libs/libNoDirectDisplay.dylib 2>/dev/null || true
echo "Built ../libs/libNoDirectDisplay.dylib ($(lipo -archs ../libs/libNoDirectDisplay.dylib))"
