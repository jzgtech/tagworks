#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$SCRIPT_DIR/../addons/ios_hello_dialog/bin"
BUILD_DIR="$SCRIPT_DIR/.build"

rm -rf "$BUILD_DIR" "$OUT_DIR/NativeHelloDialog.xcframework"
mkdir -p "$BUILD_DIR/device" "$BUILD_DIR/sim" "$OUT_DIR"

IOS_MIN_SDK="15.0"
DEVICE_SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
SIM_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"

# 1. Compile Swift -> object + module header for iOS device (arm64)
swiftc -emit-object -parse-as-library \
  -target arm64-apple-ios${IOS_MIN_SDK} \
  -sdk "$DEVICE_SDK" \
  -module-name NativeHelloDialogSwift \
  -emit-objc-header -emit-objc-header-path "$BUILD_DIR/device/NativeHelloDialogSwift-Swift.h" \
  "$SCRIPT_DIR/HelloDialogPresenter.swift" \
  -o "$BUILD_DIR/device/HelloDialogPresenter.o"

# 2. Compile Objective-C bridge -> object for iOS device (arm64)
clang -c -fobjc-arc \
  -target arm64-apple-ios${IOS_MIN_SDK} \
  -isysroot "$DEVICE_SDK" \
  -I"$SCRIPT_DIR" -I"$BUILD_DIR/device" \
  "$SCRIPT_DIR/HelloDialogBridge.m" \
  -o "$BUILD_DIR/device/HelloDialogBridge.o"

# Archive static library for device
ar rcs "$BUILD_DIR/device/libNativeHelloDialog.a" \
  "$BUILD_DIR/device/HelloDialogPresenter.o" \
  "$BUILD_DIR/device/HelloDialogBridge.o"

# 3. Compile Swift + Obj-C for iOS Simulator (arm64)
swiftc -emit-object -parse-as-library \
  -target arm64-apple-ios${IOS_MIN_SDK}-simulator \
  -sdk "$SIM_SDK" \
  -module-name NativeHelloDialogSwift \
  -emit-objc-header -emit-objc-header-path "$BUILD_DIR/sim/NativeHelloDialogSwift-Swift.h" \
  "$SCRIPT_DIR/HelloDialogPresenter.swift" \
  -o "$BUILD_DIR/sim/HelloDialogPresenter.o"

clang -c -fobjc-arc \
  -target arm64-apple-ios${IOS_MIN_SDK}-simulator \
  -isysroot "$SIM_SDK" \
  -I"$SCRIPT_DIR" -I"$BUILD_DIR/sim" \
  "$SCRIPT_DIR/HelloDialogBridge.m" \
  -o "$BUILD_DIR/sim/HelloDialogBridge.o"

ar rcs "$BUILD_DIR/sim/libNativeHelloDialog.a" \
  "$BUILD_DIR/sim/HelloDialogPresenter.o" \
  "$BUILD_DIR/sim/HelloDialogBridge.o"

# 4. Package into .xcframework
xcodebuild -create-xcframework \
  -library "$BUILD_DIR/device/libNativeHelloDialog.a" \
  -library "$BUILD_DIR/sim/libNativeHelloDialog.a" \
  -output "$OUT_DIR/NativeHelloDialog.xcframework"

echo "Built $OUT_DIR/NativeHelloDialog.xcframework"