#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/../../addons/ios_hello_dialog/bin"
BUILD_DIR="$SCRIPT_DIR/.build"

rm -rf "$BUILD_DIR" "$OUT_DIR/NativeHelloDialog.xcframework"
mkdir -p "$BUILD_DIR/device" "$BUILD_DIR/sim" "$OUT_DIR"

IOS_MIN_SDK="15.0"
DEVICE_SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
SIM_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"

# 1. Compile Objective-C bridge for iOS device (arm64)
clang -c -fobjc-arc \
  -target arm64-apple-ios${IOS_MIN_SDK} \
  -isysroot "$DEVICE_SDK" \
  -I"$SCRIPT_DIR" \
  "$SCRIPT_DIR/HelloDialogBridge.m" \
  -o "$BUILD_DIR/device/HelloDialogBridge.o"

ar rcs "$BUILD_DIR/device/libNativeHelloDialog.a" \
  "$BUILD_DIR/device/HelloDialogBridge.o"

# 2. Compile Objective-C bridge for iOS Simulator (arm64)
clang -c -fobjc-arc \
  -target arm64-apple-ios${IOS_MIN_SDK}-simulator \
  -isysroot "$SIM_SDK" \
  -I"$SCRIPT_DIR" \
  "$SCRIPT_DIR/HelloDialogBridge.m" \
  -o "$BUILD_DIR/sim/HelloDialogBridge.o"

ar rcs "$BUILD_DIR/sim/libNativeHelloDialog.a" \
  "$BUILD_DIR/sim/HelloDialogBridge.o"

# 3. Package into .xcframework
xcodebuild -create-xcframework \
  -library "$BUILD_DIR/device/libNativeHelloDialog.a" \
  -library "$BUILD_DIR/sim/libNativeHelloDialog.a" \
  -output "$OUT_DIR/NativeHelloDialog.xcframework"

echo "Built $OUT_DIR/NativeHelloDialog.xcframework"